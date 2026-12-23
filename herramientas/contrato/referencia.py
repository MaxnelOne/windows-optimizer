"""Implementación de referencia del comportamiento del contrato, sobre un registro en memoria.

No es un motor: no toca Windows. Fija, sin ambigüedad, lo que los ADR 0004 a 0008, 0011 y 0012
dicen en prosa, y comprueba los vectores de pruebas/vectores/contrato/ (ver su README). Cubre el núcleo
y los tipos registro, servicio y tarea_programada (ADR 0019), appx, caracteristica_opcional, capacidad y comando (ADR 0021). Si un ADR y este archivo se contradicen, es un error del contrato: se
corrige, no se elige.
"""
import hashlib
import json

if __package__ in (None, ''):
    from contrato import canonico, crudo, idatomo, semantica
else:
    from . import canonico, crudo, idatomo, semantica

MOTIVOS = ['MOTOR', 'EDICION', 'BUILD', 'ARQUITECTURA', 'USUARIO_DESTINO', 'IRREVERSIBLE', 'NO_APLICABLE', 'DEPENDENCIA']
DE_VALOR = ('establecer_valor', 'eliminar_valor', 'establecer_bits')
m = canonico.minus_ascii


# ---------- registro en memoria ----------
class Registro:
    """claves: {ruta completa: {nombre: valor}}, con valor {tipo, datos} en crudo, como se guarda, o
    {tipo_dato, valor}, que se codifica. La ruta empieza con la raíz: HKLM, HKLM(32) para la vista de
    32 bits, o HKU\\<sid>. Los ancestros de una clave existen siempre.
    fallas: {ruta completa: falla} simula una clave que no se puede leer ('ilegible'), que deja de
    poder leerse después de escribirla ('ilegible_al_releer') o que descarta las escrituras sin dar
    error ('no_conserva'). Para la lectura de otro proceso (ADR 0016): una clave en la que este proceso escribe
    en una copia privada ('privada'), o que esa lectura no puede comparar ('sin_independiente').
    equipo (ADR 0019): {servicios: {nombre: {inicio, retrasado, en_ejecucion, clase, falla}}, tareas: {ruta:
    {habilitada, falla}}}. falla: 'ilegible', 'acceso_denegado' al escribir, o 'no_conserva'.
    ADR 0021: apps: {nombre: {instalado (para el usuario destino), aprovisionado}}; caracteristicas: {nombre: {estado}} y
    capacidades: {nombre: {estado}}, con los estados de DISM y los pendientes (<estado>_pendiente). Una característica
    madre lleva hijas: [nombres]; apagarla apaga las hijas, encenderla no las enciende. comandos: {id del átomo:
    {actual, deja}}, una simulación del valor que el comando cambia: la captura lee actual, aplicar deja deja y revertir
    repone el valor inicial; el código del átomo no se ejecuta. Un comando falla además con 'codigo_salida' (sale con otro
    código) o 'tiempo'."""

    def __init__(self, claves, fallas=None, equipo=None):
        self.equipo = {k: {m(n): {'nombre': n, **({'retrasado': False} if k == 'servicios' else {}), **x} for n, x in (equipo or {}).get(k, {}).items()} for k in CLASES}
        self.claves = {}
        self.fallas = {m(k): v for k, v in (fallas or {}).items()}
        for ruta, valores in claves.items():
            self.crear(ruta)
            for n, v in valores.items():
                self.poner(ruta, n, v if 'datos' in v else crudo.codificar(v['tipo_dato'], v['valor']))
        self.separar()

    def separar(self, fallas=None):
        """Desde acá, lo que se escriba en una clave 'privada' no lo ve nadie más."""
        self.fallas.update({m(k): v for k, v in (fallas or {}).items()})
        self.de_windows = {r: (n, dict(v)) for r, (n, v) in self.claves.items()}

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
    if atomo['tipo'] == 'comando':  # el id lo usa solo la simulación para distinguir dos comandos del mismo intérprete
        return {**o, 'id_atomo': idatomo.derivar_id(atomo)}
    if atomo['tipo'] != 'registro':
        return dict(o)
    r = {k: o[k] for k in ('ruta', 'vista', 'nombre') if k in o}
    if o['colmena'] == 'HKCU':
        return {'destino': 'usuario', 'colmena': 'HKU', 'sid': sid, **r}
    return {'destino': 'maquina', 'colmena': o['colmena'], **r}


def raiz(resuelto):
    r = resuelto['colmena'] + ('(32)' if resuelto['vista'] == '32' else '')
    return r + '\\' + resuelto['sid'] if 'sid' in resuelto else r


AUSENTE = {'existia': False}
CLASES = ('servicios', 'tareas', 'apps', 'caracteristicas', 'capacidades', 'comandos')


def clase(o):
    """Qué clase de cosa del equipo nombra un objetivo que no es de registro."""
    if 'carpeta' in o:
        return 'tareas'
    if 'por_usuario' in o:
        return 'servicios'
    if 'ambito' in o:
        return 'apps'
    if 'interprete' in o:
        return 'comandos'
    return 'capacidades' if '~' in o['nombre'] else 'caracteristicas'


def en_equipo(o, reg):
    """Lo que nombra este objetivo, o None si no está o no es de lo que el átomo puede tocar."""
    c = clase(o)
    if c == 'tareas':
        return reg.equipo['tareas'].get(m(o['carpeta'] + o['nombre']))
    if c != 'servicios':
        return reg.equipo[c].get(m(o['id_atomo'] if c == 'comandos' else o['nombre']))
    x = reg.equipo['servicios'].get(m(o['nombre']))
    return x if x and x.get('clase', 'servicio') == ('plantilla' if o['por_usuario'] else 'servicio') else None


def capturar_equipo(o, reg):
    x = en_equipo(o, reg)
    if x is not None and x.get('falla') == 'ilegible':
        return None
    if clase(o) == 'apps' and (x is None or not x['instalado'] and not x['aprovisionado']):
        return {'instalado': False, 'aprovisionado': False}  # ausente: lo que la quita ya está hecho (ADR 0022)
    if x is None:
        return AUSENTE
    c = clase(o)
    if c == 'tareas':
        return {'existia': True, 'habilitada': x['habilitada']}
    if c == 'apps':
        return {'instalado': x['instalado'], 'aprovisionado': x['aprovisionado']}
    if c in ('caracteristicas', 'capacidades'):
        return {'estado': x['estado'].removesuffix('_pendiente')}  # un pendiente cuenta como el estado al que va (H-19)
    if c == 'comandos':
        return {'valor_inicial': x['actual'], 'aplicado': x['actual'] == x['deja']}
    if x['inicio'] == 'automatico':
        return {'existia': True, 'inicio': 'automatico_retrasado' if x.get('retrasado') else 'automatico', 'en_ejecucion': x['en_ejecucion']}
    return {'existia': True, 'inicio': x['inicio'], 'en_ejecucion': x['en_ejecucion'], **({'retrasado': True} if x.get('retrasado') else {})}


def comparable(estado):
    """en_ejecucion es informativo: que un servicio arranque o pare solo no es un cambio. aplicado es la respuesta de la
    consulta de un comando, que no se guarda."""
    return {k: v for k, v in estado.items() if k not in ('en_ejecucion', 'aplicado')}


def cumple(accion, deseado, actual):
    """La de semantica; un comando lo contesta su consulta."""
    return actual['aplicado'] if accion == 'ejecutar' else semantica.cumple(accion, deseado, actual)


def sin_fuente(a, previo):
    """True si el átomo no se podría revertir sin internet desde ese estado (ADR 0021): desinstalar, si el paquete no
    queda aprovisionado, y habilitar, si la característica no tiene sus archivos."""
    if a['tipo'] == 'appx' and a['accion'] == 'desinstalar' and a['estrategia'] != 'ninguna':
        return previo['instalado'] and not previo['aprovisionado']
    return a['tipo'] == 'caracteristica_opcional' and a['accion'] == 'habilitar' and previo['estado'] == 'deshabilitada_sin_carga'


def queda_sin_fuente(e, previo, sin_copia):
    """sin_fuente, o una aplicación instalada que el mismo plan también desaprovisiona (ADR 0022)."""
    return sin_fuente(e, previo) or e['tipo'] == 'appx' and e['accion'] == 'desinstalar' and e['estrategia'] != 'ninguna' \
        and previo['instalado'] and m(e['objetivo_resuelto']['nombre']) in sin_copia


def como_entrada(atomo):
    return {'tipo': atomo['tipo'], 'accion': atomo['accion'], 'estrategia': atomo['reversion']['estrategia']}


FALLA_COMANDO = {'codigo_salida': 'COMANDO_FALLIDO', 'tiempo': 'TIEMPO_AGOTADO'}


def dejar(o, estado, reg):
    """Escribe un estado; devuelve el código de error si el sistema lo rechaza, o None. La marca de inicio diferido se
    toca solo si el estado es automático o si hay que reponer una que no tenía efecto. Nunca detiene ni arranca nada.
    Al revertir una aplicación solo se la vuelve a registrar: el aprovisionamiento no se toca."""
    x, c = en_equipo(o, reg), clase(o)
    if x.get('falla') == 'acceso_denegado':
        return 'ACCESO_DENEGADO'
    if x.get('falla') in FALLA_COMANDO:
        return FALLA_COMANDO[x['falla']]
    if x.get('falla') == 'no_conserva':
        return None
    if c == 'tareas':
        x['habilitada'] = estado['habilitada']
        return None
    if c == 'apps':
        x.update({k: estado[k] for k in ('instalado', 'aprovisionado') if k in estado and (k == 'instalado' or not estado[k])})
        return None
    if c in ('caracteristicas', 'capacidades'):
        if estado['estado'] == 'habilitada' and x.get('apagada_sin_reiniciar'):
            return 'REINICIO_PENDIENTE'  # DISM da 0x80070032 hasta reiniciar (V-8R de B2, ADR 0021)
        if estado['estado'].startswith('deshabilitada') and x.get('reinicio_para_encender'):
            x['apagada_sin_reiniciar'] = True
        x['estado'] = estado['estado']
        for h in x.get('hijas', []) if x['estado'].startswith('deshabilitada') else []:  # DISM apaga las hijas con la madre
            hija = reg.equipo['caracteristicas'].get(m(h))
            if hija and not hija['estado'].startswith('deshabilitada'):
                hija['estado'] = 'deshabilitada'
        return None
    if c == 'comandos':
        x['actual'] = x['deja'] if estado.get('ejecutar') else estado['valor_inicial']
        return None
    if estado['inicio'].startswith('automatico'):
        x['inicio'], x['retrasado'] = 'automatico', estado['inicio'] == 'automatico_retrasado'
    else:
        x['inicio'] = estado['inicio']
        if 'retrasado' in estado:
            x['retrasado'] = estado['retrasado']
    return None


def que_deja(entrada):
    t, accion = entrada['tipo'], entrada['accion']
    if t == 'servicio':
        return {'inicio': entrada['valor']}
    if t == 'appx':
        return {'instalado' if accion == 'desinstalar' else 'aprovisionado': False}
    if t == 'caracteristica_opcional':
        return {'estado': 'habilitada' if accion == 'habilitar' else 'deshabilitada'}
    if t == 'capacidad':
        return {'estado': 'no_presente'}
    if t == 'comando':
        return {'ejecutar': True}
    return {'habilitada': accion == 'habilitar'}


def cambiar_equipo(e, reg):
    """La segunda fase para lo que no es registro. Lo confirma el propio Windows, que es otro proceso (ADR 0016)."""
    o = e['objetivo_resuelto']
    actual = capturar_equipo(o, reg)
    if actual is None or actual == AUSENTE:
        return omitir(e, 'CAPTURA_IMPOSIBLE' if actual is None else 'OBJETIVO_INEXISTENTE')
    # una aplicación que no se va a revertir solo se compara en lo que toca: si el mismo plan la quitó de la cuenta, eso no
    # frena sacarla de la imagen (ADR 0022)
    mira = que_deja(e).keys() if e['tipo'] == 'appx' and e['estrategia'] == 'ninguna' else comparable(actual).keys() | e['estado_previo'].keys()
    if any(comparable(actual).get(k) != comparable(e['estado_previo']).get(k) for k in mira):
        return omitir(e, 'MODIFICADO_ANTES')
    if error := dejar(o, que_deja(e), reg):
        if error == 'REINICIO_PENDIENTE':  # no se tocó nada: se puede volver a intentar después de reiniciar (ADR 0022)
            return omitir(e, error)
        return {**e, 'resultado': 'fallido', 'error': {'codigo': error}}
    despues = capturar_equipo(o, reg)
    if not cumple(e['accion'], e, despues):
        return {**e, 'resultado': 'fallido', 'error': {'codigo': 'PROTEGIDO'}}
    return {**e, 'resultado': 'aplicado'}


def revertir_equipo(e, reg, confirma):
    o, previo = e['objetivo_resuelto'], comparable(e['estado_previo'])
    actual = capturar_equipo(o, reg)
    if actual == AUSENTE:
        return {'resultado': 'omitido', 'error': {'codigo': 'OBJETIVO_INEXISTENTE'}}
    if actual is None:
        return {'resultado': 'fallido', 'error': {'codigo': 'ACCESO_DENEGADO'}}
    if comparable(actual) != previo:
        if not (confirma or cumple(e['accion'], e, actual)):
            return {'resultado': 'omitido', 'error': {'codigo': 'MODIFICADO_DESPUES'}}
        if e['tipo'] == 'appx' and not actual['aprovisionado'] or e['tipo'] == 'caracteristica_opcional' and \
                previo['estado'] == 'habilitada' and actual['estado'] == 'deshabilitada_sin_carga':
            return {'resultado': 'omitido', 'error': {'codigo': 'FUENTE_NO_DISPONIBLE'}}
        if error := dejar(o, {'retrasado': False, **previo} if clase(o) == 'servicios' else previo, reg):
            return {'resultado': 'omitido' if error == 'REINICIO_PENDIENTE' else 'fallido', 'error': {'codigo': error}}
        if comparable(capturar_equipo(o, reg)) != previo:
            return {'resultado': 'fallido', 'error': {'codigo': 'PROTEGIDO'}}
    return {'resultado': 'revertido'}


def capturar(accion, resuelto, reg):
    """estado_previo, o None si no se puede capturar completo. Lo que no está en el equipo da AUSENTE."""
    if 'colmena' not in resuelto:
        return capturar_equipo(resuelto, reg)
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


def confirma_otro(accion, o, reg):
    """La lectura independiente contra la propia (ADR 0016): True, False, o None si no se pudo comparar."""
    falla = reg.fallas.get(m(raiz(o) + '\\' + o['ruta']))
    if falla == 'sin_independiente':
        return None
    if falla != 'privada':
        return True
    windows = Registro({})
    windows.claves = reg.de_windows
    return capturar(accion, o, windows) == capturar(accion, o, reg)


def comprobar_vista(atomos, reg, windows, sid, simulacion=False):
    """Al abrir (ADR 0016): qué hacer, y los átomos cuya lectura propia difiere de la de otro proceso o no se
    pudo comparar. windows: el registro que ve el otro proceso. Lo que el motor no puede leer no cuenta."""
    difieren, sin_comparar = [], []
    for n, a in atomos.items():
        o = resolver(a, sid)
        if 'colmena' not in o:
            continue  # lo contesta Windows, que es otro proceso
        propia, otra = capturar(a['accion'], o, reg), capturar(a['accion'], o, windows)
        if propia is None:
            continue
        if otra is None:
            sin_comparar.append(n)
        elif propia != otra:
            difieren.append(n)
    mal = difieren or sin_comparar
    return {'accion': 'seguir' if not mal else 'avisar' if simulacion else 'bloquear', 'difieren': sorted(difieren), 'sin_comparar': sorted(sin_comparar)}


NO_CONFIRMADO = {False: 'PROTEGIDO', None: 'ACCESO_DENEGADO'}


def detectar(atomo, reg, sid):
    o = resolver(atomo, sid)
    actual = None if sin_colmena(o, reg) else capturar(atomo['accion'], o, reg)
    if actual is None:
        return 'desconocido'
    if actual == AUSENTE:
        return 'no_aplicable'
    if atomo['accion'] == 'establecer_bits' and semantica.cumple_bits(atomo, actual) is None:
        return 'desconocido'  # falta el valor o no se lee como número: no se sabe qué poner en las otras banderas (ADR 0024)
    if 'colmena' not in o and sin_fuente(como_entrada(atomo), actual):
        # una aplicación instalada sin copia en el equipo: se puede quitar, pero solo vuelve desde la Tienda (ADR 0021)
        return 'sin_copia_local' if atomo['tipo'] == 'appx' else 'no_aplicable'
    return 'aplicado' if cumple(atomo['accion'], atomo, actual) else 'no_aplicado'


def omitir(entrada, codigo):
    """Un omitido no tiene nada que revertir: no lleva estado_previo."""
    return {**{k: v for k, v in entrada.items() if k != 'estado_previo'}, 'resultado': 'omitido', 'error': {'codigo': codigo}}


def corta(atomo, hechas):
    """hechas: {id: entrada}. Un fallido u omitido corta a los que dependen de él."""
    return any(hechas[d]['resultado'] in ('fallido', 'omitido') for d in atomo['relaciones']['depende_de'] if d in hechas)


def como_valor_entero(a, e, previo):
    """Una entrada de establecer_bits va en el respaldo como establecer_valor con el número entero que queda (A-01 de R,
    ADR 0024): así la leen y la revierten igual los motores de la 0.1 a la 0.4, que no conocen establecer_bits. Si quedó
    omitida sin poder leer el valor, el número es el que quedaría sobre cero; no se escribe y no se revierte."""
    t, v = a['tipo_dato'], a['valor']
    base = semantica.numero_actual(t, previo) if isinstance(previo, dict) and 'valor_existia' in previo else None
    if base is None or t == 'REG_BINARY' and len(base) < len(v['mascara']):
        base = '00' * (len(v['mascara']) // 2) if t == 'REG_BINARY' else 0
    return {**e, 'accion': 'establecer_valor', 'valor': semantica.con_bits(t, base, v['mascara'], v['bits'])}


def preparar(atomos, reg, sid, irreversibles=False, sin_copia=None):
    """Primera fase (P-17): las entradas de todo el plan con su estado previo, sin tocar nada. irreversibles: la persona
    activó el interruptor; solo así se quita una aplicación sin copia local, y su entrada queda sin reversión (ADR 0021)."""
    if sin_copia is None:
        # una aplicación que el mismo plan también saca de la imagen se queda sin la copia de la que vuelve: cuenta solo la
        # desaprovisionar que quedó pendiente, no la omitida ni la que ya estaba hecha (ADR 0022, B-01 de R)
        primera = preparar(atomos, reg, sid, irreversibles, set())
        sin_copia = {m(e['objetivo_resuelto']['nombre']) for e in primera
                     if e['tipo'] == 'appx' and e['accion'] == 'desaprovisionar' and e['resultado'] == 'pendiente'}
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
        elif previo == AUSENTE:
            e = omitir(e, 'OBJETIVO_INEXISTENTE')
        elif a['accion'] == 'establecer_bits' and semantica.cumple_bits(a, previo) is None:
            e = omitir(e, 'CAPTURA_IMPOSIBLE')
        elif 'colmena' not in o and queda_sin_fuente(e, previo, sin_copia) and not (irreversibles and a['tipo'] == 'appx'):
            e = omitir(e, 'FUENTE_NO_DISPONIBLE')
        else:
            if 'colmena' not in o and queda_sin_fuente(e, previo, sin_copia):
                e['estrategia'] = 'ninguna'
            e.update(estado_previo={k: v for k, v in previo.items() if k != 'aplicado'},
                     resultado='ya_estaba_aplicado' if cumple(a['accion'], a, previo) else 'pendiente')
        if a['accion'] == 'establecer_bits':
            e = como_valor_entero(a, e, previo)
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
    confirmar, también con la lectura de otro proceso. Devuelve la entrada con su resultado y si hay que
    frenar todo (ADR 0016). creadas: claves que creó la sesión; se actualiza."""
    e, accion, o = entrada, entrada['accion'], entrada['objetivo_resuelto']
    if 'colmena' not in o:
        return cambiar_equipo(e, reg), False
    actual = None if sin_colmena(o, reg) else capturar(accion, o, reg)
    if actual is None:
        return omitir(e, 'COLMENA_NO_CARGADA' if sin_colmena(o, reg) else 'CAPTURA_IMPOSIBLE'), False
    if not sigue_igual(o, e['estado_previo'], actual, creadas):
        return omitir(e, 'MODIFICADO_ANTES'), False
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
        return {**e, 'resultado': 'fallido', 'error': {'codigo': 'ACCESO_DENEGADO'}}, False
    if not cumple(accion, e, despues):
        return {**e, 'resultado': 'fallido', 'error': {'codigo': 'PROTEGIDO'}}, False
    confirma = confirma_otro(accion, o, reg)
    if not confirma:
        return {**e, 'resultado': 'fallido', 'error': {'codigo': NO_CONFIRMADO[confirma]}}, True
    return {**e, 'resultado': 'aplicado'}, False


def aplicar_plan(atomos, reg, sid, falla=None, entre_fases=lambda: None, cancela=None, irreversibles=False):
    """(estado, entradas) que quedan en el disco; (None, []) si no se llegó a guardar el respaldo.
    atomos: en el orden del plan. falla (ADR 0007): 'preparar', si no se puede guardar el respaldo
    completo; {'en': i, 'reserva': bool}, si no se pudo anotar el resultado del átomo i. Con la reserva
    se anota y se cierra; sin ella, o con un corte de luz, queda lo último que se guardó. cancela: el
    átomo en curso cuando la persona canceló; se termina y se cierra. 'preparar': canceló antes del
    primer cambio. Un plan vacío tampoco deja respaldo (ADR 0014). irreversibles: el interruptor (ADR 0021)."""
    disco = preparar(atomos, reg, sid, irreversibles)
    if falla == 'preparar' or cancela == 'preparar' or not atomos:
        return None, []
    entre_fases()
    creadas = set()
    for i, a in enumerate(atomos):
        nuevas, frena = list(disco), False
        if disco[i]['resultado'] == 'pendiente':
            hechas = {x['id']: y for x, y in zip(atomos[:i], disco)}
            nuevas[i], frena = (omitir(disco[i], 'DEPENDENCIA_FALLIDA'), False) if corta(a, hechas) else cambiar(disco[i], reg, creadas)
        if falla and falla['en'] == i and not falla['reserva']:
            return 'en_curso', disco
        disco = nuevas
        codigo = 'RESPALDO_NO_DISPONIBLE' if falla and falla['en'] == i else 'ERROR_INTERNO' if frena else 'CANCELADO' if cancela == i else None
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
    """Un intento de reversión, o None si la entrada no se revierte. frena: no lo confirmó otro proceso y hay
    que frenar todo (ADR 0016); no se guarda."""
    if entrada['resultado'] not in ('pendiente', 'aplicado', 'fallido') or entrada['estrategia'] == 'ninguna':
        return None
    if 'colmena' not in entrada['objetivo_resuelto']:
        return revertir_equipo(entrada, reg, confirma)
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
    confirma = confirma_otro(accion, o, reg)
    if not confirma:
        return {'resultado': 'fallido', 'error': {'codigo': NO_CONFIRMADO[confirma]}, 'frena': True}
    return {'resultado': 'revertido', **({'claves_restantes': quedan} if quedan else {})}


def revertir_entrada(entrada, reg, motor_acciones, esquemas, confirma=False):
    """revertir, con una entrada que pudo escribir otro motor o una versión más nueva (ADR 0008)."""
    if entrada['accion'] not in motor_acciones.get(entrada['tipo'], []) or not esquemas.entrada_conocida(entrada):
        return {'resultado': 'omitido', 'error': {'codigo': 'NO_SOPORTADO_EN_MOTOR'}}
    return revertir(entrada, reg, confirma)


def revertir_varias(entradas, orden, reg, falla=None, cancela=None, entre=lambda i: None):
    """Revierte las entradas (por índice) en el orden dado y devuelve los intentos guardados. Después
    de cada una reintenta las claves_restantes de las reversiones anteriores. falla (D-10): 'inicio' si
    el respaldo no se puede leer entero o no hay espacio; {'en': índice, 'reserva': bool} si no se pudo
    anotar ese intento, que se guarda solo si alcanza la reserva. cancela: la entrada en curso cuando la
    persona canceló, que se termina y se anota. En todos los casos se frena ahí. entre(i): lo que pasa por fuera antes de la entrada i."""
    intentos = {}
    for i in () if falla == 'inicio' else orden:
        entre(i)
        r = revertir(entradas[i], reg)
        sin_confirmar = bool(r) and r.pop('frena', False)
        frena = bool(falla) and falla['en'] == i
        if frena and not falla['reserva']:
            break
        intentos[i] = r
        for j, previo in intentos.items():
            # Sin la colmena no se sabe si siguen: la lista no se toca y se reintenta cuando esté cargada.
            if j != i and previo and 'claves_restantes' in previo and not sin_colmena(entradas[j]['objetivo_resuelto'], reg):
                quedan = limpiar(raiz(entradas[j]['objetivo_resuelto']), previo.pop('claves_restantes'), reg)
                if quedan:
                    previo['claves_restantes'] = quedan
        if frena or sin_confirmar or cancela == i:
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
        if destino is None or (atomo['tipo'] in ('comando', 'appx') and destino != entorno['proceso']):
            return 'USUARIO_DESTINO'
    if atomo['reversion']['reversibilidad'] == 'irreversible' and not opciones.get('mostrar_irreversibles', False):
        return 'IRREVERSIBLE'
    if deteccion == 'sin_copia_local' and not opciones.get('mostrar_irreversibles', False):
        return 'IRREVERSIBLE'  # en este equipo no se podría revertir (ADR 0021)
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


# ---------- árbol de grupos (ADR 0017) ----------
class Arbol:
    """Lo que muestra la interfaz, derivado de la agrupación. marcadas: ids de las opciones marcadas."""

    def __init__(self, agrupacion, atomos, motivos, detecciones):
        self.temas = sorted(agrupacion['temas'], key=lambda t: (t['orden'], t['id']))
        # `orden` es solo de la pantalla: planificar no lo mira (ADR 0018). Las que no lo traen van después, por id.
        self.cars = {c['id']: c for c in sorted(agrupacion['caracteristicas'], key=lambda c: ('orden' not in c, c.get('orden', 0), c['id']))}
        self.motivos, self.detecciones = motivos, detecciones
        conj = {i: set(c['atomos']) for i, c in self.cars.items()}
        # Un conjunto no tiene átomos propios: son todos de características más chicas que contiene enteras.
        self.partes = {i: [j for j in self.cars if conj[j] < conj[i]] for i in self.cars}
        self.conjuntos = {i for i, p in self.partes.items() if p and set().union(*(conj[j] for j in p)) == conj[i]}
        orden = {t['id']: k for k, t in enumerate(self.temas)}
        self.opciones = sorted((i for i in self.cars if i not in self.conjuntos), key=lambda i: orden[self.cars[i]['tema']])
        self.visibles = [i for i in self.opciones if caracteristica_visible(self.cars[i], motivos)]
        choca = {a['id']: set(a['relaciones']['conflictos']) for a in atomos}
        self.excluye = {i: [j for j in self.visibles if j != i and any(choca[x] & conj[j] for x in conj[i])] for i in self.opciones}

    def de(self, clase, i):
        """Opciones de un grupo o de un conjunto, también las ocultas, en el orden de la pantalla."""
        return [j for j in self.opciones if (j in self.partes[i] if clase == 'conjunto' else self.cars[j]['tema'] == i)]

    def oculta(self, i):
        """Oculta solo por ser irreversible."""
        return i not in self.visibles and {self.motivos[x] for x in self.cars[i]['atomos']} <= {None, 'IRREVERSIBLE'}

    def aplicada(self, i):
        return all(self.detecciones.get(x) == 'aplicado' for x in self.cars[i]['atomos'] if self.motivos[x] is None)

    def sin_elegir(self, partes, marcadas):
        """De estas partes, las que no están marcadas y todavía se pueden marcar sin sacar otra."""
        return [i for i in partes if i not in marcadas and not marcadas & set(self.excluye[i])]

    def _grupo(self, clase, i, marcadas):
        partes = self.de(clase, i)
        ven = [j for j in partes if j in self.visibles]
        estado = 'nada' if not marcadas & set(ven) else 'en_parte' if self.sin_elegir(ven, marcadas) else 'completo'
        return {'clase': clase, 'id': i, 'estado': estado, 'visibles': len(ven), 'aplicadas': sum(map(self.aplicada, ven)),
                'ocultas': sum(map(self.oculta, partes)), 'partes': ven}

    def mostrar(self, marcadas):
        marcadas, salida = set(marcadas) & set(self.visibles), []
        for t in self.temas:
            if 'padre' in t:
                continue
            grupos = [self._grupo('grupo', g['id'], marcadas) for g in self.temas if g.get('padre') == t['id']]
            sueltas = [{'clase': 'opcion', 'id': i, 'estado': 'completo' if i in marcadas else 'nada'} for i in self.visibles if self.cars[i]['tema'] == t['id']]
            conjuntos = [self._grupo('conjunto', i, marcadas) for i in self.cars if i in self.conjuntos and self.cars[i]['tema'] == t['id']]
            ocultas = sum(g['ocultas'] for g in grupos) + sum(self.oculta(i) for i in self.de('grupo', t['id']))
            nodos = [n for n in sueltas + conjuntos + grupos if n['clase'] == 'opcion' or n['partes']]
            if nodos or ocultas:
                salida.append({'id': t['id'], 'ocultas': ocultas, 'nodos': nodos})
        return salida

    def tocar(self, clase, i, marcadas):
        """Marcar o desmarcar un nodo: (marcadas, las que se desmarcaron por excluirse, las que hay que elegir a mano)."""
        marcadas = set(marcadas) & set(self.visibles)
        if clase == 'opcion':
            if i not in self.visibles:
                return marcadas, [], []
            if i in marcadas:
                return marcadas - {i}, [], []
            fuera = marcadas & set(self.excluye[i])
            return marcadas - fuera | {i}, sorted(fuera), []
        ven = [j for j in self.de(clase, i) if j in self.visibles]
        nuevas = {j for j in self.sin_elegir(ven, marcadas) if not set(ven) & set(self.excluye[j])}
        if not nuevas and marcadas & set(ven):
            return marcadas - set(ven), [], []
        marcadas |= nuevas
        return marcadas, [], self.sin_elegir(ven, marcadas)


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
        return {k: m(v) if isinstance(v, str) else v for k, v in o.items()}
    sobre = [e for e in entradas if e['resultado'] not in ('ya_estaba_aplicado', 'omitido') and clave(e['objetivo_resuelto']) == clave(objetivo)]
    if not sobre or deteccion not in ('no_aplicado', 'sin_copia_local'):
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


def estado_ajuste(ajuste, detecciones, visibles, ausente):
    """Qué muestra un ajuste (ADR 0024 §3). detecciones: {id: resultado de detectar}; visibles: ids de átomos que pasan el
    filtro; ausente: True si falta el valor de todos los objetivos del ajuste. Devuelve {'estado', 'valor'}: estado es
    'sin_ajuste' (menos de dos valores visibles: se muestra como opción de un solo sentido), 'no_se_pudo_leer', 'actual',
    'a_medias', 'sin_configurar' u 'otro_valor'; valor, el id del valor que corresponde o None."""
    valores = [(v, [x for x in v['atomos'] if x in visibles]) for v in ajuste['valores']]
    valores = [(v, xs) for v, xs in valores if xs]
    if len(valores) < 2:
        return {'estado': 'sin_ajuste', 'valor': None}
    if any(detecciones[x] == 'desconocido' for _, xs in valores for x in xs):
        return {'estado': 'no_se_pudo_leer', 'valor': None}
    for v, xs in valores:
        if all(detecciones[x] == 'aplicado' for x in xs):
            return {'estado': 'actual', 'valor': v['id']}
    medias = [(sum(detecciones[x] == 'aplicado' for x in xs), -i, v['id']) for i, (v, xs) in enumerate(valores) if len(xs) > 1]
    medias = [x for x in medias if x[0] > 0]
    if medias:
        return {'estado': 'a_medias', 'valor': max(medias)[2]}
    return {'estado': 'sin_configurar' if ausente else 'otro_valor', 'valor': None}


def abrir_catalogo(manifiesto, contenido):
    """contenido: {ruta: texto}. Las clases desconocidas se ignoran."""
    if not version_admitida(manifiesto['version_esquema']):
        return 'rechazar'
    for f in manifiesto['archivos']:
        if f['clase'] in ('agrupacion', 'ajustes', 'ediciones', 'lote', 'textos'):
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
