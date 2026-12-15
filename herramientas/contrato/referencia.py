"""Implementación de referencia del comportamiento del contrato, sobre un registro en memoria.

No es un motor: no toca Windows. Fija, sin ambigüedad, lo que los ADR 0004, 0006, 0007, 0008 y 0011
dicen en prosa, y comprueba los vectores de pruebas/vectores/contrato/ (ver su README). Cubre solo el
núcleo y el tipo registro. Si un ADR y este archivo se contradicen, es un error del contrato: se
corrige, no se elige.
"""
if __package__ in (None, ''):
    from contrato import canonico, idatomo, semantica
else:
    from . import canonico, idatomo, semantica

MOTIVOS = ['MOTOR', 'EDICION', 'BUILD', 'ARQUITECTURA', 'USUARIO_DESTINO', 'IRREVERSIBLE', 'NO_APLICABLE', 'DEPENDENCIA']
DE_VALOR = ('establecer_valor', 'eliminar_valor')
m = canonico.minus_ascii


# ---------- registro en memoria ----------
class Registro:
    """claves: {ruta completa: {nombre: {tipo_dato, valor}}}. La ruta empieza con la raíz: HKLM,
    HKLM(32) para la vista de 32 bits, o HKU\\<sid>. Los ancestros de una clave existen siempre.
    fallas: {ruta completa: 'ilegible' | 'no_conserva'} simula una clave que no se puede leer o que
    descarta las escrituras sin dar error."""

    def __init__(self, claves, fallas=None):
        self.claves = {}
        self.fallas = {m(k): v for k, v in (fallas or {}).items()}
        for ruta, valores in claves.items():
            self.crear(ruta)
            self.claves[m(ruta)][1].update({m(n): (n, v) for n, v in valores.items()})

    def existe(self, ruta):
        return m(ruta) in self.claves

    def crear(self, ruta):
        partes = ruta.split('\\')
        for i in range(1, len(partes) + 1):
            r = '\\'.join(partes[:i])
            self.claves.setdefault(m(r), (r, {}))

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
        return {'valores': [{'nombre': n, **v} for _, (n, v) in sorted(self.claves[m(ruta)][1].items())],
                'subclaves': {self.claves[h][0].rsplit('\\', 1)[1]: self.arbol(h) for h in sorted(self.hijas(ruta))}}

    def poner_arbol(self, ruta, arbol):
        self.crear(ruta)
        self.claves[m(ruta)][1].update({m(v['nombre']): (v['nombre'], {k: v[k] for k in ('tipo_dato', 'valor')}) for v in arbol['valores']})
        for n, h in arbol['subclaves'].items():
            self.poner_arbol(ruta + '\\' + n, h)

    def volcado(self):
        return {r: {n: v for _, (n, v) in sorted(vs.items())} for _, (r, vs) in sorted(self.claves.items())}


def sin_signo(tipo_dato, leido):
    """.NET entrega DWORD y QWORD con signo; el contrato los guarda sin signo (ADR 0004)."""
    if tipo_dato == 'REG_DWORD':
        return leido % 2**32
    if tipo_dato == 'REG_QWORD':
        return str(int(leido) % 2**64)
    return leido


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
        previo.update(v or {})
    elif accion == 'eliminar_clave' and previo['clave_existia']:
        previo['arbol'] = reg.arbol(ruta)
        if semantica.niveles(previo['arbol']) > semantica.MAX_NIVELES:
            return None
    return previo


def cumple(accion, deseado, actual):
    """True si el estado capturado es el que deja la acción. Para las que eliminan, ausente = aplicado."""
    if accion == 'establecer_valor':
        return actual['valor_existia'] and all(actual[k] == deseado[k] for k in ('tipo_dato', 'valor'))
    if accion == 'eliminar_valor':
        return not actual['valor_existia']
    return actual['clave_existia'] == (accion == 'crear_clave')


def detectar(atomo, reg, sid):
    actual = capturar(atomo['accion'], resolver(atomo, sid), reg)
    if actual is None:
        return 'desconocido'
    return 'aplicado' if cumple(atomo['accion'], atomo, actual) else 'no_aplicado'


def aplicar(atomo, reg, sid):
    """Aplica sobre reg y devuelve la entrada del respaldo, sin secuencia ni momento."""
    accion, o = atomo['accion'], resolver(atomo, sid)
    e = {'id_atomo': idatomo.derivar_id(atomo), 'tipo': atomo['tipo'], 'accion': accion, 'objetivo_resuelto': o,
         'requiere': atomo['efectos']['requiere'], 'estrategia': atomo['reversion']['estrategia']}
    e.update({k: atomo[k] for k in ('valor', 'tipo_dato') if k in atomo})
    previo = capturar(accion, o, reg)
    if previo is None:
        return {**e, 'resultado': 'omitido', 'error': {'codigo': 'CAPTURA_IMPOSIBLE'}}
    e['estado_previo'] = previo
    if cumple(accion, atomo, previo):
        return {**e, 'resultado': 'ya_estaba_aplicado'}
    ruta = raiz(o) + '\\' + o['ruta']
    if reg.fallas.get(m(ruta)) != 'no_conserva':
        if accion == 'establecer_valor':
            reg.crear(ruta)
            reg.claves[m(ruta)][1][m(o['nombre'])] = (o['nombre'], {k: atomo[k] for k in ('tipo_dato', 'valor')})
        elif accion == 'eliminar_valor':
            del reg.claves[m(ruta)][1][m(o['nombre'])]
        elif accion == 'crear_clave':
            reg.crear(ruta)
        else:
            reg.borrar(ruta)
    if cumple(accion, atomo, capturar(accion, o, reg)):
        return {**e, 'resultado': 'aplicado'}
    return {**e, 'resultado': 'fallido', 'error': {'codigo': 'PROTEGIDO'}}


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
    actual = capturar(accion, o, reg)
    if actual is None:
        return {'resultado': 'fallido', 'error': {'codigo': 'ACCESO_DENEGADO'}}
    campos = ('valor_existia', 'tipo_dato', 'valor') if accion in DE_VALOR else ('clave_existia', 'arbol')
    if any(actual.get(k) != previo.get(k) for k in campos):
        if not cumple(accion, entrada, actual) and not confirma:
            return {'resultado': 'omitido', 'error': {'codigo': 'MODIFICADO_DESPUES'}}
        if accion in DE_VALOR and previo['valor_existia']:
            reg.crear(ruta)
            reg.claves[m(ruta)][1][m(o['nombre'])] = (o['nombre'], {k: previo[k] for k in ('tipo_dato', 'valor')})
        elif accion in DE_VALOR:
            reg.claves[m(ruta)][1].pop(m(o['nombre']), None)
        elif accion == 'eliminar_clave':
            reg.borrar(ruta)
            reg.poner_arbol(ruta, previo['arbol'])
    quedan = []
    if not previo['clave_existia']:
        partes = o['ruta'].split('\\')
        n = len(previo['ancestro_existente'].split('\\')) if previo['ancestro_existente'] else 0
        quedan = limpiar(base, ['\\'.join(partes[:i]) for i in range(len(partes), n, -1)], reg)
    return {'resultado': 'revertido', **({'claves_restantes': quedan} if quedan else {})}


def revertir_varias(entradas, orden, reg):
    """Revierte las entradas (por índice) en el orden dado. Después de cada una reintenta las
    claves_restantes de las reversiones anteriores."""
    intentos = {}
    for i in orden:
        r = revertir(entradas[i], reg)
        intentos[i] = r
        for j, previo in intentos.items():
            if j != i and previo and 'claves_restantes' in previo:
                quedan = limpiar(raiz(entradas[j]['objetivo_resuelto']), previo.pop('claves_restantes'), reg)
                if quedan:
                    previo['claves_restantes'] = quedan
    return [intentos[i] for i in orden]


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
    if not entiende(atomo, esquemas) or atomo['tipo'] not in entorno['motor_tipos']:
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
    deps = {a['id']: a['relaciones']['depende_de'] for a in atomos}
    salida = {}
    for x in orden:
        if any(salida[d] in ('fallido', 'omitido') for d in deps[x]):
            salida[x] = 'omitido'
        else:
            salida[x] = resultados.get(x, 'aplicado')
    return salida


def cerrar_interrumpida(entradas):
    """Cierre de un respaldo en_curso encontrado al abrir. entradas: [(resultado, detección actual)].
    No escribe en el sistema."""
    return ['aplicado' if r == 'pendiente' and d == 'aplicado' else 'fallido' if r == 'pendiente' else r for r, d in entradas]


# ---------- raíz de respaldos (ADR 0007) ----------
CONFIABLES = {'S-1-5-18', 'S-1-5-32-544'}


def raiz_segura(carpeta):
    """carpeta: {propietario, es_enlace, acl_protegida, escriben: [sid]}. Sin carpeta, el motor la crea."""
    if carpeta is None:
        return 'crear'
    segura = (carpeta['propietario'] in CONFIABLES and not carpeta['es_enlace'] and carpeta['acl_protegida']
              and set(carpeta['escriben']) <= CONFIABLES)
    return 'usar' if segura else 'rechazar'
