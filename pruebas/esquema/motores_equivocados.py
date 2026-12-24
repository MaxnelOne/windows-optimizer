"""Comprueba que los vectores distinguen un motor bueno de uno equivocado (N-03 de T-004).

    python -I pruebas/esquema/motores_equivocados.py

Cada motor equivocado es la implementación de referencia con un solo cambio, hecho en memoria: no
escribe nada. Está detectado si al menos un vector da otra cosa. El primer grupo son los 16 que
pasaban los 85 vectores de la entrega de T-003; el último, los de las aclaraciones de T-007 (ADR 0014):
los 4 del punto 4 de T-004 llevan "punto 4" en el nombre.
"""
import os
import sys
import types

DIR = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(DIR))
sys.path.insert(0, os.path.join(RAIZ, 'herramientas'))
from contrato import vectores  # noqa: E402
from contrato.esquemas import Esquemas  # noqa: E402

REF = os.path.join(RAIZ, 'herramientas', 'contrato', 'referencia.py')
VECTORES = os.path.join(RAIZ, 'pruebas', 'vectores', 'contrato')

_CUMPLE = '''def cumple(accion, deseado, actual):
    """La de semantica; un comando lo contesta su consulta."""
    return actual['aplicado'] if accion == 'ejecutar' else semantica.cumple(accion, deseado, actual)
'''
_COMPARAR = '''def cumple(accion, deseado, actual):
    if accion != 'establecer_valor' or not actual['valor_existia']:
        return semantica.cumple(accion, deseado, actual)
    a, b = actual['crudo'], crudo.codificar(deseado['tipo_dato'], deseado['valor'])
    return %s
'''
_ORDEN = ('    orden, faltan = [], set(peso)\n    while faltan:\n', '''    orden, faltan = [], set(peso)

    def poner(x):
        for d in sorted(por_id[x]['relaciones']['depende_de'], key=peso.get):
            poner(d)
        if x not in orden:
            orden.append(x)
    for x in sorted(peso, key=peso.get):
        poner(x)
    faltan.clear()
    while faltan:
''')

N03 = [
    ('no compara el tipo del valor', _CUMPLE, _COMPARAR % "a['datos'] == b['datos']"),
    ('compara textos sin distinguir mayúsculas', _CUMPLE,
     _COMPARAR % "a == b or 'valor' in crudo.legible(a) and a['tipo'] == b['tipo'] and m(str(crudo.legible(a)['valor'])) == m(str(deseado['valor']))"),
    ('pone una dependencia justo antes de quien la pide', *_ORDEN),
    ('no ve conflictos con átomos arrastrados', "for x in peso for y in por_id[x]['relaciones']['conflictos'] if y in peso", "for x in elegidos for y in por_id[x]['relaciones']['conflictos'] if y in elegidos"),
    ('usa la última característica en lugar de la primera', 'min(peso.get(x, k), k)', 'max(peso.get(x, k), k)'),
    ('no desempata por id del tema', "k = (0, temas[c['tema']], c['tema'],", "k = (0, temas[c['tema']], '',"),
    ('revierte con estrategia ninguna', " or entrada['estrategia'] == 'ninguna'", ''),
    ('no repone un valor si alguien borró su clave', "            reg.poner(ruta, o['nombre'], previo['crudo'])", "            if reg.existe(ruta):\n                reg.poner(ruta, o['nombre'], previo['crudo'])"),
    ('ignora una dependencia que no está en el catálogo', "motivos.get(d, 'MOTOR')", 'motivos.get(d)'),
    ('DEPENDENCIA pisa otro motivo', "if motivos[a['id']] is None and any(", "if motivos[a['id']] != 'DEPENDENCIA' and any("),
    ('trata motivo como campo crítico', "INFORMATIVOS = {'evidencia', 'motivo'}", "INFORMATIVOS = {'evidencia'}"),
    ('no trata valor ni tipo_dato como campos críticos', "'valor', 'tipo_dato', 'alcance'", "'alcance'"),
    ('no trata deteccion como campo crítico', "'alcance', 'deteccion',", "'alcance',"),
    ('corta en 24 niveles', '> semantica.MAX_NIVELES', '> semantica.MAX_NIVELES - 1'),
    ('rechaza una raíz cuyo dueño es SYSTEM', "carpeta['propietario'] in CONFIABLES", "carpeta['propietario'] == 'S-1-5-32-544'"),
    ('pisa una clave recreada sin avisar', 'if not cumple(accion, entrada, actual) and not confirma', 'if accion in DE_VALOR and not cumple(accion, entrada, actual) and not confirma'),
]
OTROS = [
    ('revierte con la forma legible y no con el crudo', "reg.poner(ruta, o['nombre'], previo['crudo'])", "reg.poner(ruta, o['nombre'], crudo.codificar(previo.get('tipo_dato', 'REG_SZ'), previo.get('valor', '')))"),
    ('no limpia las claves que creó', "quedan = limpiar(base", 'quedan = [] and limpiar(base'),
    ('borra una clave creada aunque tenga algo', 'if reg.vacia(completa):', 'if True:'),
    ('no reintenta claves_restantes', 'for j, previo in intentos.items():', 'for j, previo in ():'),
    ('revierte lo que ya estaba aplicado', "not in ('pendiente', 'aplicado', 'fallido') or", "not in ('pendiente', 'aplicado', 'fallido', 'ya_estaba_aplicado') or"),
    ('no revierte un fallido', "not in ('pendiente', 'aplicado', 'fallido') or", "not in ('pendiente', 'aplicado') or"),
    ('pisa sin avisar lo que se cambió después', 'and not confirma:', 'and False:'),
    ('escribe en la HKCU del proceso', "'colmena': 'HKU', 'sid': sid", "'colmena': 'HKU', 'sid': 'S-1-5-21-1111111111-2222222222-3333333333-500'"),
    ('no mira si la colmena está cargada', "return 'sid' in resuelto and not reg.existe(raiz(resuelto))", 'return False'),
    ('da por aplicado lo que no pudo releer', "    if despues is None:\n", "    if despues is None:\n        return {**e, 'resultado': 'aplicado'}\n    if False:\n"),
    ('filtra por tipo y no por acción', "atomo['accion'] not in entorno['motor_acciones'].get(atomo['tipo'], [])", "atomo['tipo'] not in entorno['motor_acciones']"),
    ('revierte una acción que no conoce', "entrada['accion'] not in motor_acciones.get(entrada['tipo'], []) or ", ''),
    ('revierte una entrada con un campo que no conoce', 'or not esquemas.entrada_conocida(entrada)', ''),
    ('compara el UBR en todo el rango', "entorno['build'] == r['minimo'] and", ''),
    ('no propaga la dependencia', "= 'DEPENDENCIA'\n                cambio = True", "= 'DEPENDENCIA'"),
    ('trata evidencia como campo crítico', "INFORMATIVOS = {'evidencia', 'motivo'}", "INFORMATIVOS = {'motivo'}"),
    ('un omitido no corta a sus dependientes', "in ('fallido', 'omitido') for d", "in ('fallido',) for d"),
    ('escribe aunque no pudo guardar el respaldo completo', "if falla == 'preparar' or cancela", 'if cancela'),
    ('sigue si no pudo anotar el resultado', "if falla and falla['en'] == i and not falla['reserva']:", 'if False:'),
    ('con la reserva, sigue con el resto del plan', "'RESPALDO_NO_DISPONIBLE' if falla and falla['en'] == i else", ''),
    ('deja pendiente lo que se canceló', "[omitir(e, codigo) if e['resultado'] == 'pendiente' else e for e in disco]", 'disco'),
    ('no relee antes de escribir', "if not sigue_igual(o, e['estado_previo'], actual, creadas):", 'if False:'),
    ('compara solo el valor, no las claves', 'return ahora <= antes and antes - ahora <= creadas', 'return True'),
    ('toma como ajenas las claves que creó la sesión', 'antes - ahora <= creadas', 'antes == ahora'),
    ('captura cada átomo justo antes de escribirlo', "actual = None if sin_colmena(o, reg) else capturar(accion, o, reg)\n    if actual is None:\n        return omitir", "actual = None if sin_colmena(o, reg) else capturar(accion, o, reg)\n    if actual:\n        e = {**e, 'estado_previo': actual}\n    if actual is None:\n        return omitir"),
    ('calcula solo el espacio del archivo', 'return 3 * maximo + MARGEN', 'return tamano'),
    ('revierte sin poder leer el respaldo o sin espacio', "for i in () if falla == 'inicio' else orden:", 'for i in orden:'),
    ('sigue revirtiendo si no pudo anotar el intento', "        if frena and not falla['reserva']:\n            break", "        if frena and not falla['reserva']:\n            continue"),
    ('sigue revirtiendo después de usar la reserva', 'if frena or sin_confirmar or cancela == i:', 'if sin_confirmar or cancela == i:'),
    ('RF-10: mira solo las entradas del propio átomo', "e['resultado'] not in ('ya_estaba_aplicado', 'omitido') and", "e['resultado'] not in ('ya_estaba_aplicado', 'omitido') and e['id_atomo'] == id_atomo and"),
    ('RF-10: cuenta ya_estaba_aplicado', "not in ('ya_estaba_aplicado', 'omitido') and clave", "not in ('omitido',) and clave"),
    ('RF-10: avisa de lo ya revertido', " and 'revertido' not in u.get('reversiones', [])", ''),
    ('RF-10: no mira el objetivo', " and clave(e['objetivo_resuelto']) == clave(objetivo)", ''),
    ('usa un catálogo con un hash que no coincide', "texto is None or hashlib.sha256(texto.encode('utf-8')).hexdigest() != f['sha256']", 'texto is None'),
    ('abre una versión MAYOR que no es la suya', "return version_esquema.split('.')[0] == '1'", 'return True'),
    ('junta el requiere de lo que no escribió', "if res in ('aplicado', 'fallido')", 'if True'),
    ('cierra como aplicado todo lo pendiente', "r == 'pendiente' and d == 'aplicado'", "r == 'pendiente'"),
    ('usa una raíz de respaldos que es un enlace', "not carpeta['es_enlace'] and", ''),
]

_FASE1 = """        if corta(a, hechas):
            e = omitir(e, 'DEPENDENCIA_FALLIDA')
        elif previo is None:
            e = omitir(e, 'COLMENA_NO_CARGADA' if sin_colmena(o, reg) else 'CAPTURA_IMPOSIBLE')
"""
_FALTABAN = "[omitir(e, codigo) if e['resultado'] == 'pendiente' else e for e in disco]"
_ANOTAR = "        if falla and falla['en'] == i and not falla['reserva']:\n"
ACLARACIONES = [
    ('punto 4: si no se pudo capturar y falló la dependencia, anota la captura', _FASE1, """        if previo is None:
            e = omitir(e, 'COLMENA_NO_CARGADA' if sin_colmena(o, reg) else 'CAPTURA_IMPOSIBLE')
        elif corta(a, hechas):
            e = omitir(e, 'DEPENDENCIA_FALLIDA')
"""),
    ('punto 4: no corta los dependientes en la fase 1', _FASE1, _FASE1.replace('if corta(a, hechas):', 'if False:')),
    ('punto 4: toma como ajenas las claves que creó un fallido', "(faltantes(o, despues) if despues else set())\n",
     "(faltantes(o, despues) if despues else set()) if despues and cumple(accion, e, despues) else set()\n"),
    ('punto 4: al cancelar, los que dependen de un omitido llevan otro motivo', _FALTABAN,
     "[omitir(e, 'DEPENDENCIA_FALLIDA' if corta(x, {y['id']: z for y, z in zip(atomos, disco)}) else codigo) if e['resultado'] == 'pendiente' else e for x, e in zip(atomos, disco)]"),
    ('D-15: al aplicar no pide lo de revertir después', 'return escrito + MARGEN + espacio_necesario(escrito + otros, claves_creadas)', 'return espacio_necesario(tamano, [0] * len(claves_creadas))'),
    ('D-15: no cuenta el respaldo ya escrito', 'return escrito + MARGEN + espacio_necesario(escrito + otros', 'return MARGEN + espacio_necesario(escrito + otros'),
    ('D-15: deja un solo margen', 'return escrito + MARGEN + espacio', 'return escrito + espacio'),
    ('D-15: no cuenta los otros respaldos', 'espacio_necesario(escrito + otros,', 'espacio_necesario(escrito,'),
    ('D-15: no cuenta las claves que puede crear', 'espacio_necesario(escrito + otros, claves_creadas)', 'espacio_necesario(escrito + otros, [0] * len(claves_creadas))'),
    ('punto 2: omite lo que ya estaba aplicado si falla su dependencia', _ANOTAR,
     "        if disco[i]['resultado'] == 'ya_estaba_aplicado' and corta(a, {x['id']: y for x, y in zip(atomos[:i], disco)}):\n"
     "            nuevas[i] = omitir(disco[i], 'DEPENDENCIA_FALLIDA')\n" + _ANOTAR),
    ('punto 2: en la fase 1 conserva lo que ya estaba aplicado', _FASE1,
     _FASE1.replace('if corta(a, hechas):', "if corta(a, hechas) and not (previo and cumple(a['accion'], a, previo)):")),
    ('punto 3: cancelar en el último cierra completo', "'CANCELADO' if cancela == i else None", "'CANCELADO' if cancela == i < len(atomos) - 1 else None"),
    ('punto 3: frenar en el último cierra completo', "'RESPALDO_NO_DISPONIBLE' if falla and falla['en'] == i else", "'RESPALDO_NO_DISPONIBLE' if falla and falla['en'] == i < len(atomos) - 1 else"),
    ('modificado antes le gana a la dependencia', "(omitir(disco[i], 'DEPENDENCIA_FALLIDA'), False) if corta(a, hechas) else cambiar(disco[i], reg, creadas)",
     "cambiar(disco[i], reg, creadas) if not corta(a, hechas) or not sigue_igual(disco[i]['objetivo_resuelto'], disco[i]['estado_previo'], capturar(a['accion'], disco[i]['objetivo_resuelto'], reg) or {}, creadas) else (omitir(disco[i], 'DEPENDENCIA_FALLIDA'), False)"),
    ('punto 6: deja respaldo de un plan vacío', ' or not atomos:', ':'),
    ('punto 6: deja respaldo si se canceló antes del primer cambio', " or cancela == 'preparar'", ''),
    ('punto 6: no deja respaldo si todo estaba aplicado', ' or not atomos:', " or not any(e['resultado'] == 'pendiente' for e in disco):"),
    ('punto 6: cancelar una reversión no la frena', 'if frena or sin_confirmar or cancela == i:', 'if frena or sin_confirmar:'),
    ('punto 7: borra un respaldo entero que no llegó a su nombre', "if c.get('temporal') == 'entero':", 'if False:'),
    ('punto 7: borra una carpeta con archivos ajenos', "if c.get('otros') or c.get('temporal') == 'ilegible'", "if c.get('temporal') == 'ilegible'"),
    ('M-05: borra una carpeta cuyo temporal no se pudo leer', " or c.get('temporal') == 'ilegible'", ''),
    ('M-05: toma por cortado un JSON completo que no cumple el esquema', "return 'ilegible', None", "return 'cortado', None"),
    ('M-05: borra una carpeta que no pudo listar', "if c.get('listable') is False:", 'if False:'),
    ('M-05: toma por ausente un respaldo sin permiso de lectura', "    if 'respaldo' in c:\n", "    if c.get('respaldo', 'ilegible') != 'ilegible':\n"),
    ('M-06: cierra como interrumpido todo lo que recupera', "'recuperar_y_cerrar' if c['estado'] == 'en_curso' else 'recuperar_y_usar'", "'recuperar_y_cerrar'"),
    ('punto 8: solo limpia la reserva de lo que está en curso', "'borra': sobra}", "'borra': sobra if c['estado'] == 'en_curso' else []}"),
    ('punto 9: limpia una carpeta con un respaldo ilegible', "    if 'respaldo' in c:\n        return {'accion': 'saltear', 'borra': []}", "    if 'respaldo' in c:\n        return {'accion': 'saltear', 'borra': sobra}"),
]

GRUPOS = [
    ('0016: no compara al abrir', "'seguir' if not mal else", "'seguir' if True else"),
    ('0016: al abrir solo avisa', "'avisar' if simulacion else 'bloquear'", "'avisar'"),
    ('0016: toma por igual lo que no pudo comparar', "    mal = difieren or sin_comparar\n", "    mal = difieren\n"),
    ('0016: no confirma con otro proceso', "    if falla != 'privada':\n", "    if True:\n"),
    ('0016: al aplicar no frena', "        return {**e, 'resultado': 'fallido', 'error': {'codigo': NO_CONFIRMADO[confirma]}}, True\n", "        return {**e, 'resultado': 'fallido', 'error': {'codigo': NO_CONFIRMADO[confirma]}}, False\n"),
    ('0016: da por revertido lo que otro proceso no ve', "    confirma = confirma_otro(accion, o, reg)\n    if not confirma:\n        return {'resultado'", "    confirma = True\n    if not confirma:\n        return {'resultado'"),
    ('0016: al revertir no frena', 'if frena or sin_confirmar or cancela == i:', 'if frena or cancela == i:'),
    ('pendiente 3: sin la colmena da por limpiadas las claves', " and not sin_colmena(entradas[j]['objetivo_resuelto'], reg):\n", ':\n'),
    ('0017: cuenta un conjunto como una opción más', "self.conjuntos = {i for i, p in self.partes.items() if p and", "self.conjuntos = {i for i, p in self.partes.items() if False and"),
    ('0017: marca también lo oculto', "ven = [j for j in self.de(clase, i) if j in self.visibles]\n        nuevas", "ven = self.de(clase, i)\n        nuevas"),
    ('0017: elige por la persona entre las que se excluyen', "if not set(ven) & set(self.excluye[j])}", '}'),
    ('0017: deja marcadas dos que se excluyen', 'return marcadas - fuera | {i}', 'return marcadas | {i}'),
    ('0017: un grupo en parte se desmarca', 'if not nuevas and marcadas & set(ven):', 'if marcadas & set(ven):'),
    ('0017: no dice cuántas oculta', "'ocultas': sum(map(self.oculta, partes))", "'ocultas': 0"),
    ('0017: cuenta como oculta la de otra versión de Windows', "<= {None, 'IRREVERSIBLE'}", "<= {None, 'IRREVERSIBLE', 'BUILD'}"),
    ('0017: conserva marcada una opción que se ocultó', "        marcadas, salida = set(marcadas) & set(self.visibles), []", "        marcadas, salida = set(marcadas), []\n        self.visibles = self.visibles + sorted(marcadas - set(self.visibles))\n        self.excluye = {**{i: [] for i in self.visibles}, **self.excluye}"),
    ('0017: el grupo con elecciones pendientes figura completo', "'en_parte' if self.sin_elegir(ven, marcadas) else 'completo'", "'en_parte' if any(not set(ven) & set(self.excluye[j]) for j in self.sin_elegir(ven, marcadas)) else 'completo'"),
    ('0017: cuenta aplicada una opción a medias', "return all(self.detecciones", "return any(self.detecciones"),
    ('0018: no mira el orden', "('orden' not in c, c.get('orden', 0), c['id'])", "c['id']"),
    ('0018: pone primero las que no tienen orden', "('orden' not in c, c.get('orden', 0), c['id'])", "(c.get('orden', -1), c['id'])"),
    ('0018: toma el orden 0 como si faltara', "('orden' not in c, c.get('orden', 0), c['id'])", "(not c.get('orden'), c.get('orden', 0), c['id'])"),
    ('0018: compara el orden como texto', "('orden' not in c, c.get('orden', 0), c['id'])", "('orden' not in c, str(c.get('orden', 0)), c['id'])"),
    ('0018: no desempata por id', "('orden' not in c, c.get('orden', 0), c['id'])", "('orden' not in c, c.get('orden', 0), [-ord(x) for x in c['id']])"),
    ('0018: ordena las opciones y no los conjuntos', "for i in self.cars if i in self.conjuntos and", "for i in sorted(self.conjuntos) if"),
    ('0018: usa el orden también en el plan', "k = (0, temas[c['tema']], c['tema'], c['id'], i, x)", "k = (0, temas[c['tema']], c['tema'], f\"{c.get('orden', 10**6):09}\" + c['id'], i, x)"),
]

EQUIPO = [
    ('0019: compara también si el servicio está en ejecución', "if k not in ('en_ejecucion', 'aplicado')}", "if k != 'aplicado'}"),
    ('0019: da por apagado un servicio detenido', "        return {'existia': True, 'inicio': 'automatico_retrasado' if", "        return {'existia': True, 'inicio': 'deshabilitado' if not x['en_ejecucion'] else 'automatico_retrasado' if"),
    ('0019: detiene el servicio al apagarlo', "        x['inicio'] = estado['inicio']\n", "        x['inicio'], x['en_ejecucion'] = estado['inicio'], False\n"),
    ('0019: confunde el inicio diferido con el automático', "'automatico_retrasado' if x.get('retrasado') else 'automatico'", "'automatico'"),
    ('0019: borra la marca de inicio diferido al apagar', "    else:\n        x['inicio'] = estado['inicio']\n", "    else:\n        x['inicio'], x['retrasado'] = estado['inicio'], False\n"),
    ('0019: no repone la marca de inicio diferido', "{'retrasado': False, **previo} if clase(o) == 'servicios' else previo", "{k: v for k, v in previo.items() if k != 'retrasado'}"),
    ('0019: toca un controlador', "x.get('clase', 'servicio') == ('plantilla' if o['por_usuario'] else 'servicio')", "x.get('clase', 'servicio') != ('servicio' if o['por_usuario'] else 'plantilla')"),
    ('0019: detecta mirando las instancias', "    x = reg.equipo['servicios'].get(m(o['nombre']))\n", "    x = reg.equipo['servicios'].get(m(o['nombre'])) if not o['por_usuario'] else next((dict(s, clase='plantilla') for n, s in reg.equipo['servicios'].items() if n.startswith(m(o['nombre']) + '_')), None)\n"),
    ('0019: muestra lo que no existe', "        return 'sin_copia_local' if atomo['tipo'] == 'appx' else 'no_aplicable'\n", "        return 'no_aplicado'\n"),
    ('0019: busca la tarea sin mirar la carpeta', "return reg.equipo['tareas'].get(m(o['carpeta'] + o['nombre']))", "return next((t for n, t in reg.equipo['tareas'].items() if n.endswith('\\\\' + m(o['nombre']))), None)"),
    ('0019: no relee después de escribir', "    if not cumple(e['accion'], e, despues):\n", "    if False:\n"),
    ('0019: toma el acceso denegado por aplicado', "    if x.get('falla') == 'acceso_denegado':\n        return 'ACCESO_DENEGADO'\n", ''),
    ('0019: no relee antes de escribir', "    if any(comparable(actual).get(k) != comparable(e['estado_previo']).get(k) for k in mira):\n", "    if False:\n"),
    ('0019: pisa sin avisar lo que se cambió después', "if not (confirma or cumple(e['accion'], e, actual)):\n            return {'resultado': 'omitido', 'error': {'codigo': 'MODIFICADO_DESPUES'}}\n", "if False:\n            return None\n"),
    ('0019: da por revertido lo que ya no existe', "        return {'resultado': 'omitido', 'error': {'codigo': 'OBJETIVO_INEXISTENTE'}}\n", "        return {'resultado': 'revertido'}\n"),
    ('0021: quita una app que no tiene de dónde volver', "    if a['tipo'] == 'appx' and a['accion'] == 'desinstalar' and a['estrategia'] != 'ninguna':\n        return previo['instalado'] and not previo['aprovisionado']\n", "    if a['tipo'] == 'appx':\n        return False\n"),
    ('0021: no cuenta el pendiente de reinicio', "x['estado'].removesuffix('_pendiente')", "x['estado']"),
    ('0021: repone el comando sin mirar si lo cambiaron', "'aplicado': x['actual'] == x['deja']}", "'aplicado': True}"),
    ('0021: muestra las apps con otra cuenta', "atomo['tipo'] in ('comando', 'appx') and", "atomo['tipo'] == 'comando' and"),
    ('0021: no apaga las hijas con la madre', "if x['estado'].startswith('deshabilitada') else []:", "if False else []:"),
    ('0021: distingue los comandos por intérprete', "m(o['id_atomo'] if c == 'comandos' else o['nombre'])", "m(o['interprete'] if c == 'comandos' else o['nombre'])"),
    ('0022: da por quitada una aplicación que no se puede leer', "    if x is not None and x.get('falla') == 'ilegible':\n        return None\n", ""),
    ('0022: da por inexistente una aplicación que no está', "        return {'instalado': False, 'aprovisionado': False}  # ausente", "        return AUSENTE  # ausente"),
    ('0022: deja reversible la que el plan saca de la imagen', "and m(e['objetivo_resuelto']['nombre']) in sin_copia", "and False"),
    ('0022: compara todo en una aplicación sin reversión', "que_deja(e).keys() if e['tipo'] == 'appx' and e['estrategia'] == 'ninguna' else", ""),
    ('0022: da por fallido encender sin reiniciar', "        if error == 'REINICIO_PENDIENTE':  # no se tocó", "        if False:  # no se tocó"),
    ('0019: no relee después de volver', "        if comparable(capturar_equipo(o, reg)) != previo:\n", "        if False:\n"),
]


def detectan(fuente, esq):
    """Casos que un motor con esta fuente da mal."""
    mod = types.ModuleType('contrato.referencia_equivocada')
    mod.__package__ = 'contrato'
    exec(compile(fuente, 'referencia', 'exec'), mod.__dict__)
    vectores.ref, vectores.Registro = mod, mod.Registro
    try:
        return [f'{f[0]}:{f[1]}' for f in vectores.correr(VECTORES, esq)[0] if f[3] != f[4]]
    except Exception as e:  # un motor que se cae también está detectado
        return [f'se cae con {type(e).__name__}']


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    with open(REF, encoding='utf-8') as f:
        fuente = f.read()
    esq = Esquemas()
    problemas = [f'la referencia sin cambios falla: {x}' for x in detectan(fuente, esq)]
    for grupo, motores in (('los 16 de N-03', N03), ('otros', OTROS), ('aclaraciones de T-007, T-009a y T-010', ACLARACIONES), ('ADR 0016 a 0018', GRUPOS), ('servicios y tareas (ADR 0019)', EQUIPO)):
        bien = 0
        for nombre, antes, despues in motores:
            if fuente.count(antes) != 1:
                problemas.append(f'{nombre}: el texto a cambiar aparece {fuente.count(antes)} veces')
                continue
            casos = detectan(fuente.replace(antes, despues), esq)
            bien += bool(casos)
            print(f'{"detectado" if casos else "PASA     "} {nombre}: {casos[0] if casos else "ningún vector lo distingue"}')
            if not casos:
                problemas.append(nombre)
        print(f'{grupo}: {bien}/{len(motores)}')
    for p in problemas:
        print('  -', p)
    print('RESULTADO:', 'FALLA' if problemas else 'OK')
    return 1 if problemas else 0


if __name__ == '__main__':
    sys.exit(main())
