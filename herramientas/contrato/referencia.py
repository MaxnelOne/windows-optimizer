"""Implementación de referencia del comportamiento del contrato, sobre un registro en memoria.

No es un motor: no toca Windows. Fija, sin ambigüedad, lo que los ADR 0004 a 0008, 0011 y 0012
dicen en prosa, y comprueba los vectores de pruebas/vectores/contrato/ (ver su README). Cubre solo el
núcleo y el tipo registro. Si un ADR y este archivo se contradicen, es un error del contrato: se
corrige, no se elige.
"""
import hashlib
import json

if __package__ in (None, ''):
    from contrato import canonico, crudo, idatomo, semantica
else:
    from . import canonico, crudo, idatomo, semantica

MOTIVOS = ['MOTOR', 'EDICION', 'BUILD', 'ARQUITECTURA', 'USUARIO_DESTINO', 'IRREVERSIBLE', 'NO_APLICABLE', 'DEPENDENCIA']
DE_VALOR = ('establecer_valor', 'eliminar_valor')
m = canonico.minus_ascii
cumple = semantica.cumple


# ---------- registro en memoria ----------
class Registro:
    """claves: {ruta completa: {nombre: valor}}, con valor {tipo, datos} en crudo, como se guarda, o
    {tipo_dato, valor}, que se codifica. La ruta empieza con la raíz: HKLM, HKLM(32) para la vista de
    32 bits, o HKU\\<sid>. Los ancestros de una clave existen siempre.
    fallas: {ruta completa: falla} simula una clave que no se puede leer ('ilegible'), que deja de
    poder leerse después de escribirla ('ilegible_al_releer') o que descarta las escrituras sin dar
    error ('no_conserva')."""

    def __init__(self, claves, fallas=None):
        self.claves = {}
        self.fallas = {m(k): v for k, v in (fallas or {}).items()}
        for ruta, valores in claves.items():
            self.crear(ruta)
            for n, v in valores.items():
                self.poner(ruta, n, v if 'datos' in v else crudo.codificar(v['tipo_dato'], v['valor']))

    def existe(self, ruta):
        return m(ruta) in self.claves

    def crear(self, ruta):
        partes = ruta.split('\\')
        for i in range(1, len(partes) + 1):
            r = '\\'.join(partes[:i])
            self.claves.setdefault(m(r), (r, {}))

    def poner(self, ruta, nombre, valor_crudo):
        """Crea las claves que falten y escribe tipo y bytes tal cual."""
        self.crear(ruta)
        self.claves[m(ruta)][1][m(nombre)] = (nombre, valor_crudo)

    def quitar(self, ruta, nombre):
        self.claves[m(ruta)][1].pop(m(nombre), None)

    def hijas(self, ruta):
        pre = m(ruta) + '\\'
        return {r for r in self.claves if r.startswith(pre) and '\\' not in r[len(pre):]}

    def vacia(self, ruta):
        return not self.claves[m(ruta)][1] and not self.hijas(ruta)

    def borrar(self, ruta):
        for r in [r for r in self.claves if r == m(ruta) or r.startswith(m(ruta) + '\\')]:
            del self.claves[r]

    def leer(self, ruta, nombre):
        v = self.claves.get(m(ruta), (None, {}))[1].get(m(nombre))
        return v[1] if v else None

    def arbol(self, ruta):
        return {'valores': [{'nombre': n, **crudo.legible(v)} for _, (n, v) in sorted(self.claves[m(ruta)][1].items())],
                'subclaves': {self.claves[h][0].rsplit('\\', 1)[1]: self.arbol(h) for h in sorted(self.hijas(ruta))}}

    def poner_arbol(self, ruta, arbol):
        self.crear(ruta)
        for v in arbol['valores']:
            self.poner(ruta, v['nombre'], crudo.codificar(v['tipo_dato'], v['valor']))
        for n, h in arbol['subclaves'].items():
            self.poner_arbol(ruta + '\\' + n, h)

    def volcado(self):
        return {r: {n: v for _, (n, v) in sorted(vs.items())} for _, (r, vs) in sorted(self.claves.items())}


# ---------- detectar, aplicar, revertir (ADR 0004 y 0007) ----------
def resolver(atomo, sid):
    """objetivo_resuelto. La colmena dice dónde se escribe; alcance no interviene."""
    o = atomo['objetivo']
    r = {k: o[k] for k in ('ruta', 'vista', 'nombre') if k in o}
    if o['colmena'] == 'HKCU':
        return {'destino': 'usuario', 'colmena': 'HKU', 'sid': sid, **r}
    return {'destino': 'maquina', 'colmena': o['colmena'], **r}


def raiz(resuelto):
    r = resuelto['colmena'] + ('(32)' if resuelto['vista'] == '32' else '')
    return r + '\\' + resuelto['sid'] if 'sid' in resuelto else r


def capturar(accion, resuelto, reg):
    """estado_previo, o None si no se puede capturar completo."""
    base = raiz(resuelto)
    ruta = base + '\\' + resuelto['ruta']
    if reg.fallas.get(m(ruta)) == 'ilegible':
        return None
    previo = {'clave_existia': reg.existe(ruta)}
    if not previo['clave_existia']:
        partes = resuelto['ruta'].split('\\')
        while partes and not reg.existe(base + '\\' + '\\'.join(partes)):
            partes.pop()
        previo['ancestro_existente'] = '\\'.join(partes)
    if accion in DE_VALOR:
        v = reg.leer(ruta, resuelto['nombre'])
        previo['valor_existia'] = v is not None
        if v:
            previo.update(crudo=v, **crudo.legible(v))
    elif accion == 'eliminar_clave' and previo['clave_existia']:
        previo['arbol'] = reg.arbol(ruta)
        if semantica.niveles(previo['arbol']) > semantica.MAX_NIVELES or not _todo_legible(previo['arbol']):
            return None
    return previo


def _todo_legible(arbol):
    return all('valor' in v for v in arbol['valores']) and all(_todo_legible(h) for h in arbol['subclaves'].values())


def sin_colmena(resuelto, reg):
    """La colmena del usuario destino no está cargada: en 1.0.0 nunca se carga (ADR 0005)."""
    return 'sid' in resuelto and not reg.existe(raiz(resuelto))


def detectar(atomo, reg, sid):
    o = resolver(atomo, sid)
    actual = None if sin_colmena(o, reg) else capturar(atomo['accion'], o, reg)
    if actual is None:
        return 'desconocido'
    return 'aplicado' if cumple(atomo['accion'], atomo, actual) else 'no_aplicado'


def omitir(entrada, codigo):
    """Un omitido no tiene nada que revertir: no lleva estado_previo."""
    return {**{k: v for k, v in entrada.items() if k != 'estado_previo'}, 'resultado': 'omitido', 'error': {'codigo': codigo}}


def corta(atomo, hechas):
    """hechas: {id: entrada}. Un fallido u omitido corta a los que dependen de él."""
    return any(hechas[d]['resultado'] in ('fallido', 'omitido') for d in atomo['relaciones']['depende_de'] if d in hechas)


def preparar(atomos, reg, sid):
    """Primera fase (P-17): las entradas de todo el plan con su estado previo, sin tocar nada."""
    hechas = {}
    for a in atomos:
        o = resolver(a, sid)
        e = {'id_atomo': idatomo.derivar_id(a), 'tipo': a['tipo'], 'accion': a['accion'], 'objetivo_resuelto': o,
             'requiere': a['efectos']['requiere'], 'estrategia': a['reversion']['estrategia']}
        e.update({k: a[k] for k in ('valor', 'tipo_dato') if k in a})
        previo = None if sin_colmena(o, reg) else capturar(a['accion'], o, reg)
        if corta(a, hechas):
            e = omitir(e, 'DEPENDENCIA_FALLIDA')
        elif previo is None:
            e = omitir(e, 'COLMENA_NO_CARGADA' if sin_colmena(o, reg) else 'CAPTURA_IMPOSIBLE')
        else:
            e.update(estado_previo=previo, resultado='ya_estaba_aplicado' if cumple(a['accion'], a, previo) else 'pendiente')
        hechas[a['id']] = e
    return list(hechas.values())


def faltantes(o, previo):
    """Rutas completas, en minúscula, de las claves de objetivo.ruta que no existían en esa captura."""
    if previo['clave_existia']:
        return set()
    partes = o['ruta'].split('\\')
    n = len(previo['ancestro_existente'].split('\\')) if previo['ancestro_existente'] else 0
    return {m(raiz(o) + '\\' + '\\'.join(partes[:i])) for i in range(n + 1, len(partes) + 1)}


def sigue_igual(o, previo, actual, creadas):
    """True si nada cambió desde la captura, salvo las claves que creó esta misma sesión."""
    if any(actual.get(k) != previo.get(k) for k in ('valor_existia', 'crudo', 'arbol')):
        return False
    antes, ahora = faltantes(o, previo), faltantes(o, actual)
    return ahora <= antes and antes - ahora <= creadas


def cambiar(entrada, reg, creadas):
    """Segunda fase, para una entrada pendiente: releer, comparar con lo capturado, escribir y
    confirmar. Devuelve la entrada con su resultado. creadas: claves que creó la sesión; se actualiza."""
    e, accion, o = entrada, entrada['accion'], entrada['objetivo_resuelto']
    actual = None if sin_colmena(o, reg) else capturar(accion, o, reg)
    if actual is None:
        return omitir(e, 'COLMENA_NO_CARGADA' if sin_colmena(o, reg) else 'CAPTURA_IMPOSIBLE')
    if not sigue_igual(o, e['estado_previo'], actual, creadas):
        return omitir(e, 'MODIFICADO_ANTES')
    ruta = raiz(o) + '\\' + o['ruta']
    if reg.fallas.get(m(ruta)) != 'no_conserva':
        if accion == 'establecer_valor':
            reg.poner(ruta, o['nombre'], crudo.codificar(e['tipo_dato'], e['valor']))
        elif accion == 'eliminar_valor':
            reg.quitar(ruta, o['nombre'])
        elif accion == 'crear_clave':
            reg.crear(ruta)
        else:
            reg.borrar(ruta)
    if reg.fallas.get(m(ruta)) == 'ilegible_al_releer':
        reg.fallas[m(ruta)] = 'ilegible'
    despues = capturar(accion, o, reg)
    creadas |= faltantes(o, actual) - (faltantes(o, despues) if despues else set())
    if despues is None:
        return {**e, 'resultado': 'fallido', 'error': {'codigo': 'ACCESO_DENEGADO'}}
    if cumple(accion, e, despues):
        return {**e, 'resultado': 'aplicado'}
    return {**e, 'resultado': 'fallido', 'error': {'codigo': 'PROTEGIDO'}}


def aplicar_plan(atomos, reg, sid, falla=None, entre_fases=lambda: None, cancela=None):
    """(estado, entradas) que quedan en el disco; (None, []) si no se llegó a guardar el respaldo.
    atomos: en el orden del plan. falla (ADR 0007): 'preparar', si no se puede guardar el respaldo
    completo; {'en': i, 'reserva': bool}, si no se pudo anotar el resultado del átomo i. Con la reserva
    se anota y se cierra; sin ella, o con un corte de luz, queda lo último que se guardó. cancela: el
    átomo en curso cuando la persona canceló; se termina y se cierra. 'preparar': canceló antes del
    primer cambio. Un plan vacío tampoco deja respaldo (ADR 0014)."""
    disco = preparar(atomos, reg, sid)
    if falla == 'preparar' or cancela == 'preparar' or not atomos:
        return None, []
    entre_fases()
    creadas = set()
    for i, a in enumerate(atomos):
        nuevas = list(disco)
        if disco[i]['resultado'] == 'pendiente':
            hechas = {x['id']: y for x, y in zip(atomos[:i], disco)}
            nuevas[i] = omitir(disco[i], 'DEPENDENCIA_FALLIDA') if corta(a, hechas) else cambiar(disco[i], reg, creadas)
        if falla and falla['en'] == i and not falla['reserva']:
            return 'en_curso', disco
        disco = nuevas
        codigo = 'RESPALDO_NO_DISPONIBLE' if falla and falla['en'] == i else 'CANCELADO' if cancela == i else None
        if codigo:
            return 'incompleto', [omitir(e, codigo) if e['resultado'] == 'pendiente' else e for e in disco]
    return 'completo', disco


def aplicar(atomo, reg, sid):
    """La entrada que deja un plan de un solo átomo, sin secuencia ni momento."""
    return aplicar_plan([atomo], reg, sid)[1][0]


MARGEN, POR_ENTRADA = 16 * 2**20, 8192


def espacio_necesario(tamano, claves_creadas):
    """Bytes libres que hacen falta para una operación; es lo que se pide al revertir (ADR 0007). tamano: bytes del respaldo listo para
    guardar. claves_creadas: por cada entrada que va a recibir un resultado o un intento, la suma de
    los largos, en caracteres, de las rutas de las claves que puede llevar en claves_restantes."""
    maximo = tamano + sum(POR_ENTRADA + 6 * c for c in claves_creadas)
    return 3 * maximo + MARGEN


def espacio_para_aplicar(tamano, claves_creadas, otros=0):
    """Bytes libres para aplicar y además poder revertir todo después (D-15). claves_creadas: por cada
    entrada pendiente, la suma de los largos de las rutas que puede crear. otros: bytes de los demás
    respaldos con claves_restantes, que una reversión también actualiza."""
    escrito = tamano + POR_ENTRADA * len(claves_creadas)
    return escrito + MARGEN + espacio_necesario(escrito + otros, claves_creadas)


def limpiar(base, rutas, reg):
    """Borra de la más profunda a la menos profunda las claves vacías; devuelve las que quedan."""
    quedan = []
    for r in rutas:
        completa = base + '\\' + r
        if reg.existe(completa):
            if reg.vacia(completa):
                reg.borrar(completa)
            else:
                quedan.append(r)
    return quedan


def revertir(entrada, reg, confirma=False):
    """Un intento de reversión, o None si la entrada no se revierte."""
    if entrada['resultado'] not in ('pendiente', 'aplicado', 'fallido') or entrada['estrategia'] == 'ninguna':
        return None
    accion, o, previo = entrada['accion'], entrada['objetivo_resuelto'], entrada['estado_previo']
    base = raiz(o)
    ruta = base + '\\' + o['ruta']
    if sin_colmena(o, reg):
        return {'resultado': 'omitido', 'error': {'codigo': 'COLMENA_NO_CARGADA'}}
    actual = capturar(accion, o, reg)
    if actual is None:
        return {'resultado': 'fallido', 'error': {'codigo': 'ACCESO_DENEGADO'}}
    campos = ('valor_existia', 'crudo') if accion in DE_VALOR else ('clave_existia', 'arbol')
    if any(actual.get(k) != previo.get(k) for k in campos):
        if not cumple(accion, entrada, actual) and not confirma:
            return {'resultado': 'omitido', 'error': {'codigo': 'MODIFICADO_DESPUES'}}
        if accion in DE_VALOR and previo['valor_existia']:
            reg.poner(ruta, o['nombre'], previo['crudo'])
        elif accion in DE_VALOR:
            reg.quitar(ruta, o['nombre'])
        elif accion == 'eliminar_clave':
            reg.borrar(ruta)
            reg.poner_arbol(ruta, previo['arbol'])
    quedan = []
    if not previo['clave_existia']:
        partes = o['ruta'].split('\\')
        n = len(previo['ancestro_existente'].split('\\')) if previo['ancestro_existente'] else 0
        quedan = limpiar(base, ['\\'.join(partes[:i]) for i in range(len(partes), n, -1)], reg)
    return {'resultado': 'revertido', **({'claves_restantes': quedan} if quedan else {})}


def revertir_entrada(entrada, reg, motor_acciones, esquemas, confirma=False):
    """revertir, con una entrada que pudo escribir otro motor o una versión más nueva (ADR 0008)."""
    if entrada['accion'] not in motor_acciones.get(entrada['tipo'], []) or not esquemas.entrada_conocida(entrada):
        return {'resultado': 'omitido', 'error': {'codigo': 'NO_SOPORTADO_EN_MOTOR'}}
    return revertir(entrada, reg, confirma)


def revertir_varias(entradas, orden, reg, falla=None, cancela=None):
    """Revierte las entradas (por índice) en el orden dado y devuelve los intentos guardados. Después
    de cada una reintenta las claves_restantes de las reversiones anteriores. falla (D-10): 'inicio' si
    el respaldo no se puede leer entero o no hay espacio; {'en': índice, 'reserva': bool} si no se pudo
    anotar ese intento, que se guarda solo si alcanza la reserva. cancela: la entrada en curso cuando la
    persona canceló, que se termina y se anota. En todos los casos se frena ahí."""
    intentos = {}
    for i in () if falla == 'inicio' else orden:
        r = revertir(entradas[i], reg)
        frena = bool(falla) and falla['en'] == i
        if frena and not falla['reserva']:
            break
        intentos[i] = r
        for j, previo in intentos.items():
            if j != i and previo and 'claves_restantes' in previo:
                quedan = limpiar(raiz(entradas[j]['objetivo_resuelto']), previo.pop('claves_restantes'), reg)
                if quedan:
                    previo['claves_restantes'] = quedan
        if frena or cancela == i:
            break
    return list(intentos.values())


def leer_archivo(x, esquemas):
    """(cómo está, estado) de un respaldo.json o su temporal, a partir de su texto."""
    try:
        doc = json.loads(x['texto'])
    except ValueError:
        return 'cortado', None
    if esquemas.validar('respaldo', doc):  # incluye lo que no es un objeto y otra MAYOR
        return 'ilegible', None
    return 'entero', doc['estado']


def abrir_carpeta(c, esquemas):
    """Qué hacer al abrir con una carpeta de la raíz (ADR 0007). c: respaldo = 'entero' o
    'ilegible'; temporal = 'entero', 'cortado' (se leyó y no es un JSON completo) o 'ilegible'; sin el
    campo, el archivo no está. estado: el del respaldo entero o, si falta, el del temporal entero.
    En vez de cómo está, un archivo puede traer {texto}, que se clasifica acá. listable: false si no se pudo
    listar la carpeta. reserva y otros (archivos que no son del programa), si los hay. Devuelve la acción y los archivos que se borran."""
    if c.get('listable') is False:
        return {'accion': 'saltear', 'borra': []}
    c = dict(c)
    for k in ('temporal', 'respaldo'):
        if isinstance(c.get(k), dict):
            c[k], estado = leer_archivo(c[k], esquemas)
            c['estado'] = estado or c.get('estado')
    sobra = (['respaldo.json.tmp'] if 'temporal' in c else []) + (['reserva.bin'] if c.get('reserva') else [])
    if c.get('respaldo') == 'entero':
        return {'accion': 'cerrar' if c['estado'] == 'en_curso' else 'usar', 'borra': sobra}
    if 'respaldo' in c:
        return {'accion': 'saltear', 'borra': []}
    if c.get('temporal') == 'entero':
        return {'accion': 'recuperar_y_cerrar' if c['estado'] == 'en_curso' else 'recuperar_y_usar', 'borra': [x for x in sobra if x == 'reserva.bin']}
    return {'accion': 'saltear' if c.get('otros') or c.get('temporal') == 'ilegible' else 'borrar_carpeta', 'borra': []}


# ---------- compatibilidad (ADR 0008) ----------
CRITICOS = {'tipo', 'accion', 'objetivo', 'valor', 'tipo_dato', 'alcance', 'deteccion', 'reversion', 'requisitos', 'relaciones'}
INFORMATIVOS = {'evidencia', 'motivo'}


def entiende(atomo, esquemas):
    """False si el átomo trae en un campo crítico una clave o un valor que este contrato no conoce."""
    for _, ruta, _ in esquemas.validar('atomo', atomo):
        partes = ruta.strip('/').split('/')
        if partes[0] in CRITICOS and not INFORMATIVOS & set(partes):
            return False
    return True


# ---------- filtro (ADR 0006) ----------
def _build(requisito, entorno):
    if 'rangos' not in requisito:
        return True
    for r in requisito['rangos']:
        if 'familias' in r and entorno.get('familia') not in r['familias']:
            continue
        if not r['minimo'] <= entorno['build'] <= r.get('maximo', entorno['build']):
            continue
        if entorno['build'] == r['minimo'] and entorno['ubr'] < r.get('ubr_minimo', 0):
            continue
        return True
    return False


def motivo_propio(atomo, entorno, opciones, deteccion, esquemas):
    if not entiende(atomo, esquemas) or atomo['accion'] not in entorno['motor_acciones'].get(atomo['tipo'], []):
        return 'MOTOR'
    req = atomo['requisitos']
    if req['ediciones']['incluye'] != ['*'] and entorno.get('familia') not in req['ediciones']['incluye']:
        return 'EDICION'
    if not _build(req['build'], entorno):
        return 'BUILD'
    if req['arquitecturas']['incluye'] != ['*'] and entorno['arquitectura'] not in req['arquitecturas']['incluye']:
        return 'ARQUITECTURA'
    if atomo['alcance'] == 'usuario':
        destino = entorno.get('usuario_destino')
        if destino is None or (atomo['tipo'] == 'comando' and destino != entorno['proceso']):
            return 'USUARIO_DESTINO'
    if atomo['reversion']['reversibilidad'] == 'irreversible' and not opciones.get('mostrar_irreversibles', False):
        return 'IRREVERSIBLE'
    if deteccion == 'no_aplicable':
        return 'NO_APLICABLE'
    return None


def filtrar(atomos, entorno, opciones, detecciones, esquemas):
    """{id: motivo o None}. DEPENDENCIA se propaga hasta que no cambia nada."""
    motivos = {a['id']: motivo_propio(a, entorno, opciones, detecciones.get(a['id']), esquemas) for a in atomos}
    cambio = True
    while cambio:
        cambio = False
        for a in atomos:
            if motivos[a['id']] is None and any(motivos.get(d, 'MOTOR') for d in a['relaciones']['depende_de']):
                motivos[a['id']] = 'DEPENDENCIA'
                cambio = True
    return motivos


# ---------- plan (ADR 0011) ----------
def caracteristica_visible(c, motivos):
    visibles = [x for x in c['atomos'] if motivos[x] is None]
    return bool(visibles) and (c['aplicacion'] == 'los_compatibles' or len(visibles) == len(c['atomos']))


def planificar(seleccion, agrupacion, atomos, motivos):
    """{'orden': [...], 'arrastrados': [...]} o {'conflictos': [[a, b], ...]}."""
    por_id = {a['id']: a for a in atomos}
    temas = {t['id']: t['orden'] for t in agrupacion['temas']}
    peso = {}
    for c in agrupacion['caracteristicas']:
        if c['id'] in seleccion and caracteristica_visible(c, motivos):
            for i, x in enumerate(c['atomos']):
                if motivos[x] is None:
                    k = (0, temas[c['tema']], c['tema'], c['id'], i, x)
                    peso[x] = min(peso.get(x, k), k)
    elegidos = set(peso)
    pila = sorted(peso)
    while pila:
        for d in por_id[pila.pop()]['relaciones']['depende_de']:
            if d not in peso:
                peso[d] = (1, 0, '', '', 0, d)
                pila.append(d)
    choques = sorted({tuple(sorted((x, y))) for x in peso for y in por_id[x]['relaciones']['conflictos'] if y in peso})
    if choques:
        return {'conflictos': [list(c) for c in choques]}
    orden, faltan = [], set(peso)
    while faltan:
        listo = min((x for x in faltan if not faltan & set(por_id[x]['relaciones']['depende_de'])), key=lambda x: peso[x])
        orden.append(listo)
        faltan.remove(listo)
    return {'orden': orden, 'arrastrados': sorted(set(peso) - elegidos)}


def ejecutar(orden, atomos, resultados):
    """Resultado de cada átomo del plan. resultados: {id: resultado} de los que no dan 'aplicado' por
    sí mismos. Un fallo corta solo a sus dependientes."""
    por_id, hechas = {a['id']: a for a in atomos}, {}
    for x in orden:
        hechas[x] = {'resultado': 'omitido' if corta(por_id[x], hechas) else resultados.get(x, 'aplicado')}
    return {x: e['resultado'] for x, e in hechas.items()}


FUERZA = ['nada', 'reiniciar_explorer', 'cerrar_sesion', 'reiniciar']


def juntar_requiere(entradas):
    """Lo único que se pide al terminar. entradas: [(resultado, requiere)]."""
    return max((r if r in FUERZA else 'reiniciar' for res, r in entradas if res in ('aplicado', 'fallido')), key=FUERZA.index, default='nada')


def deshecho_por_fuera(id_atomo, objetivo, entradas, deteccion):
    """RF-10. entradas: las de todos los respaldos, de la más vieja a la más nueva. Se mira la última
    que tocó el mismo objetivo, sea de este átomo o de otro."""
    def clave(o):
        return {k: m(v) for k, v in o.items()}
    sobre = [e for e in entradas if e['resultado'] not in ('ya_estaba_aplicado', 'omitido') and clave(e['objetivo_resuelto']) == clave(objetivo)]
    if not sobre or deteccion != 'no_aplicado':
        return False
    u = sobre[-1]
    return u['resultado'] == 'aplicado' and u['id_atomo'] == id_atomo and 'revertido' not in u.get('reversiones', [])


def cerrar_interrumpida(entradas):
    """Cierre de un respaldo en_curso encontrado al abrir. entradas: [(resultado, detección actual)].
    No escribe en el sistema."""
    return ['aplicado' if r == 'pendiente' and d == 'aplicado' else 'fallido' if r == 'pendiente' else r for r, d in entradas]


# ---------- apertura del catálogo y de un respaldo (ADR 0008 y 0012) ----------
def version_admitida(version_esquema):
    return version_esquema.split('.')[0] == '1'


def abrir_catalogo(manifiesto, contenido):
    """contenido: {ruta: texto}. Las clases desconocidas se ignoran."""
    if not version_admitida(manifiesto['version_esquema']):
        return 'rechazar'
    for f in manifiesto['archivos']:
        if f['clase'] in ('agrupacion', 'ediciones', 'lote', 'textos'):
            texto = contenido.get(f['ruta'])
            if texto is None or hashlib.sha256(texto.encode('utf-8')).hexdigest() != f['sha256']:
                return 'rechazar'
    return 'usar'


# ---------- raíz de respaldos (ADR 0007) ----------
CONFIABLES = {'S-1-5-18', 'S-1-5-32-544'}


def raiz_segura(carpeta):
    """carpeta: {propietario, es_enlace, acl_protegida, escriben: [sid]}. Sin carpeta, el motor la crea."""
    if carpeta is None:
        return 'crear'
    segura = (carpeta['propietario'] in CONFIABLES and not carpeta['es_enlace'] and carpeta['acl_protegida']
              and set(carpeta['escriben']) <= CONFIABLES)
    return 'usar' if segura else 'rechazar'
