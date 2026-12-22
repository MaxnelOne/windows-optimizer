"""Genera los átomos de registro del catálogo: fuentes -> crudo -> normalizado -> catálogo (T-006).

    python -I herramientas/pipeline/extraer.py                  (escribe el catálogo y el informe)
    python -I herramientas/pipeline/extraer.py --verificar      (no escribe; sale 1 si algo cambiaría)
    python -I herramientas/pipeline/extraer.py --intermedios    (además deja crudo y normalizado en salida/)

Entradas: los clones fijados en fuentes/fuentes.lock.json y fuentes/decisiones/registro.json. Las fuentes
dicen qué claves y valores se cambian; las decisiones, qué se publica, con qué textos y con qué respaldo.
Salidas: catalogo/atomos/registro.json, los textos atomo.reg-* de catalogo/i18n/es/catalogo.json, el manifiesto
y fuentes/COBERTURA.md. Misma entrada, mismos bytes: ninguna salida lleva fecha.

Los clones se leen como texto: nada de ellos se ejecuta ni se importa.
"""
import argparse
import collections
import fnmatch
import hashlib
import os
import re
import sys

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico, idatomo, manifiesto  # noqa: E402
from pipeline import fuentes, inventario, lectores, lectores_texto  # noqa: E402

RAIZ = fuentes.RAIZ
DECISIONES = os.path.join(RAIZ, 'fuentes', 'decisiones', 'registro.json')
LOTE = os.path.join(RAIZ, 'catalogo', 'atomos', 'registro.json')
TEXTOS = os.path.join(RAIZ, 'catalogo', 'i18n', 'es', 'catalogo.json')
INFORME = os.path.join(RAIZ, 'fuentes', 'COBERTURA.md')
EXTRACTOR = {'nombre': 'registro', 'version': '1.1.0'}
MINIMO_FUENTES = 2
SIN_VERIFICAR = ' Sin verificar: Microsoft no documenta este ajuste.'
PALABRAS_IGUALES = 8  # umbral de docs/licencias/reglas-para-el-catalogo.md

MOTIVOS = {
    'una_fuente': 'Una sola fuente, sin el cambio exacto en Microsoft', 'contradictorio': 'Las fuentes se contradicen', 'otra_edicion': 'Otra edición de Windows',
    'ignorado': 'Windows 11 lo ignora', 'sin_efecto': 'Sin efecto propio', 'repetido': 'Repetido', 'no_expresable': 'No se puede expresar como una opción',
    'equipo_administrado': 'Solo con cuenta de trabajo o equipo administrado', 'otro_programa': 'Es de otro programa, no de Windows',
    'no_escribible': 'Windows no deja escribirla',
    'debilita_seguridad': 'Debilita la seguridad (P-31)', 'duda_seguridad': 'Duda sobre la seguridad (P-31)',
    'protegido': 'Toca una protección de Windows y no consta que la mejore (P-31)', 'sin_saber': 'No se sabe qué hace', 'rompe': 'Rompe algo que se usa, sin una mejora medible', 'no_existe': 'No existe en Windows 11', 'otra_tanda': 'Se decide en otra tanda'}

COLMENAS = {'hkcu': 'HKCU', 'hkey_current_user': 'HKCU', 'hklm': 'HKLM', 'hkey_local_machine': 'HKLM',
            'hku': 'HKU', 'hkey_users': 'HKU', 'hkcr': 'HKCR', 'hkey_classes_root': 'HKCR'}
TIPOS = {'dword': 'REG_DWORD', 'qword': 'REG_QWORD', 'string': 'REG_SZ', 'sz': 'REG_SZ', 'expandstring': 'REG_EXPAND_SZ',
         'binary': 'REG_BINARY', 'hex': 'REG_BINARY', 'hex(b)': 'REG_QWORD', 'hex(2)': 'REG_EXPAND_SZ', 'hex(7)': 'REG_MULTI_SZ'}


class ErrorExtraccion(Exception):
    """Las fuentes y las decisiones no cierran: no se genera nada."""


# --- normalizar ------------------------------------------------------------------------------------

def normalizar(crudo):
    """Núcleo del átomo a partir de un registro crudo: misma clave, nombre, tipo y dato => mismo núcleo."""
    colmena, _, ruta = crudo['clave'].partition('\\')
    colmena = COLMENAS.get(colmena.rstrip(':').lower())
    if colmena is None or not ruta:
        raise ErrorExtraccion(f'{crudo["archivo"]}:{crudo["linea"]["desde"]}: clave sin colmena conocida: {crudo["clave"]}')
    if colmena == 'HKCR':  # ADR 0002: HKCR no existe en el contrato
        colmena, ruta = 'HKLM', 'SOFTWARE\\Classes\\' + ruta
    objetivo = {'colmena': colmena, 'ruta': ruta.strip('\\'), 'vista': 'nativa'}
    if crudo['nombre'] is not None and not crudo['accion'].endswith('_clave'):
        objetivo['nombre'] = crudo['nombre']
    nucleo = {'tipo': 'registro', 'accion': crudo['accion'], 'objetivo': objetivo}
    if crudo['accion'] == 'establecer_valor':
        nucleo['tipo_dato'], nucleo['valor'] = dato(crudo)
    return nucleo


def dato(crudo):
    """(tipo_dato, valor) del contrato."""
    es_reg = crudo['archivo'].endswith('.reg')
    tipo, texto = TIPOS.get(crudo['tipo'].lower()), crudo['dato']
    if tipo is None:
        raise ErrorExtraccion(f'{crudo["archivo"]}:{crudo["linea"]["desde"]}: tipo desconocido {crudo["tipo"]}')
    if tipo == 'REG_DWORD':
        n = int(texto, 16 if es_reg or texto.lower().startswith('0x') else 10)
        if not 0 <= n <= 0xFFFFFFFF:
            raise ErrorExtraccion(f'{crudo["archivo"]}:{crudo["linea"]["desde"]}: {texto} no entra en un DWORD')
        return tipo, n
    if es_reg and tipo != 'REG_SZ':
        datos = bytes.fromhex(texto.replace(',', ''))
        if tipo == 'REG_BINARY':
            return tipo, datos.hex()
        if tipo == 'REG_QWORD':
            return tipo, str(int.from_bytes(datos, 'little'))
        valor = datos.decode('utf-16-le')
        return tipo, valor.removesuffix('\0') if tipo == 'REG_EXPAND_SZ' else valor.rstrip('\0').split('\0')
    if tipo == 'REG_QWORD':
        return tipo, str(int(texto, 0))
    if tipo == 'REG_BINARY':
        return tipo, bytes.fromhex(re.sub(r'[\s,]|0x', '', texto)).hex()
    return tipo, re.sub(r'\\(.)', r'\1', texto[1:-1]) if es_reg else texto


# --- armar el catálogo -----------------------------------------------------------------------------

def licencia(auditoria, archivo):
    """SPDX efectivo de un archivo: el del repo, salvo que una excepción lo prohíba."""
    for e in auditoria.get('excepciones', []):
        if fnmatch.fnmatchcase(archivo, e['patron']) and e['uso'] == 'prohibido':
            raise ErrorExtraccion(f'{auditoria["id"]}: {archivo} tiene uso prohibido')
    return auditoria['licencia']['spdx']


def procedencia(registros, microsoft, lock, auditoria, extractor=EXTRACTOR):
    salida = [{'clase_fuente': 'microsoft', 'clase': 'hecho', **m} for m in microsoft]
    for r in registros:
        salida.append({'clase_fuente': 'proyecto', 'clase': 'hecho', 'proyecto': r['proyecto'], 'commit': lock[r['proyecto']]['sha'],
                       'archivo': r['archivo'], 'linea': r['linea'], 'opcion': r['opcion'], 'extractor': extractor,
                       'spdx': licencia(auditoria[r['proyecto']], r['archivo'])})
    return sorted(salida, key=lambda f: (f['clase_fuente'], f.get('proyecto', f.get('documento')), f.get('archivo', f.get('referencia')),
                                         f.get('linea', {}).get('desde', 0), f.get('opcion', f.get('identificador'))))


def clave(objetivo):
    """(colmena, ruta, nombre) para comparar sin distinguir mayúsculas. Sirve para un objetivo y para una decisión."""
    return objetivo['colmena'], canonico.minus_ascii(objetivo['ruta']), canonico.minus_ascii(objetivo.get('nombre', '*'))


def armar(normalizados, decisiones, lock, auditoria):
    """(átomos ordenados, textos). normalizados: [(crudo, núcleo)] de HKCU y HKLM."""
    por_id = collections.defaultdict(list)
    for crudo, nucleo in normalizados:
        por_id[idatomo.derivar_id(nucleo)].append(crudo)
    desconocida = {'fuente': 'ninguna', 'nivel': 'desconocido'}
    atomos, textos = [], {}
    for d in decisiones['incluir']:
        atomo = {'tipo': 'registro', 'accion': d['accion'],
                 'objetivo': {'colmena': d['colmena'], 'ruta': d['ruta'], 'nombre': d['nombre'], 'vista': 'nativa'}}
        atomo.update({k: d[k] for k in ('tipo_dato', 'valor') if k in d})
        atomo['id'] = idatomo.derivar_id(atomo)
        registros = por_id.get(atomo['id'], [])
        # Alcanza con que Microsoft documente el cambio exacto: es la fuente preferida (RF-14, I-03 de T-010).
        if len({r['proyecto'] for r in registros}) < MINIMO_FUENTES and not any(m['respalda'] == 'cambio' for m in d['microsoft']):
            raise ErrorExtraccion(f'{d["ruta"]}\\{d["nombre"]} = {d.get("valor")}: menos de {MINIMO_FUENTES} fuentes hacen este cambio y Microsoft no lo documenta')
        directiva = re.match(r'(?i)software\\(policies|microsoft\\windows\\currentversion\\policies)\\', d['ruta'])
        atomo.update({
            'alcance': 'sistema' if d['colmena'] == 'HKLM' else 'usuario',
            'efectos': {'directiva': {'es_directiva': True, 'pisable_por': ['gpo_dominio', 'mdm']} if directiva else {'es_directiva': False},
                        'requiere': d['requiere'], 'riesgo': d['riesgo']},
            'relaciones': {'conflictos': [], 'depende_de': sorted(d.get('depende_de', []))},
            'requisitos': {'arquitecturas': {'evidencia': desconocida, 'incluye': ['*']},
                           'build': d.get('build', {'evidencia': desconocida}),
                           'ediciones': d.get('ediciones', {'evidencia': desconocida, 'incluye': ['*']})},
            'reversion': {'estrategia': 'ninguna', 'motivo': 'datos_eliminados', 'reversibilidad': 'irreversible'} if d.get('irreversible') else
                         {'estrategia': 'restaurar_estado_previo', 'motivo': 'estado_previo_capturable', 'reversibilidad': 'reversible',
                          **({'no_vuelve': d['no_vuelve']} if 'no_vuelve' in d else {})},
            'procedencia': procedencia(registros, d['microsoft'], lock, auditoria)})
        atomos.append(atomo)
        textos.update({f'atomo.{atomo["id"]}.{k}': v for k, v in d['textos'].items()})
        if not d['microsoft']:
            textos[f'atomo.{atomo["id"]}.descripcion'] += SIN_VERIFICAR
    mismos = collections.defaultdict(list)
    for a in atomos:
        mismos[idatomo.clave_propiedad(a)].append(a['id'])
    for a in atomos:
        a['relaciones']['conflictos'] = sorted(set(mismos[idatomo.clave_propiedad(a)]) - {a['id']})
    if len({a['id'] for a in atomos}) != len(atomos):
        raise ErrorExtraccion('hay una decisión repetida')
    return sorted(atomos, key=lambda a: a['id']), textos


def datos_por_valor(normalizados):
    """{(colmena, ruta, nombre): {dato: {proyectos}}}."""
    salida = collections.defaultdict(lambda: collections.defaultdict(set))
    for crudo, n in normalizados:
        salida[clave(n['objetivo'])][f'{n.get("tipo_dato", "")} {n["valor"]}' if 'valor' in n else n['accion']].add(crudo['proyecto'])
    return salida


def sin_decidir(normalizados, decisiones):
    """{valor: motivo} de los valores de los grupos cerrados sin decisión propia. Con 2 fuentes de acuerdo, el motivo es None:
    hay que decidir. En los grupos de `regla_seguridad` nunca: lo que no se rescató a mano queda afuera (P-31)."""
    decididos = {clave(d) for d in decisiones['incluir']} | {clave(v) for e in decisiones['excluir'] for v in e['valores']}
    salida = {}
    for k, datos in sorted(datos_por_valor(normalizados).items()):
        if k in decididos or k[2] == '*' or inventario.grupo(inventario.Op(*k)) not in [('aplica', g) for g in decisiones['grupos_cerrados']]:
            continue
        if inventario.grupo(inventario.Op(*k))[1] in decisiones.get('regla_seguridad', []):
            salida[k] = 'protegido'
            continue
        acuerdo = max(len(p) for p in datos.values()) >= MINIMO_FUENTES
        salida[k] = None if acuerdo else 'una_fuente' if len(set().union(*datos.values())) == 1 else 'contradictorio'
    return salida


def comprobar_decisiones(normalizados, decisiones):
    """En un grupo cerrado, todo valor en el que coinciden 2 fuentes tiene decisión; y toda exclusión, un candidato y un motivo."""
    faltan = [k for k, motivo in sin_decidir(normalizados, decisiones).items() if motivo is None]
    if faltan:
        raise ErrorExtraccion(f'valores sin decisión en grupos cerrados: {faltan}')
    conocidos = {clave(n['objetivo']) for _, n in normalizados}
    excluidos = [clave(v) for e in decisiones['excluir'] for v in e['valores']]
    sobran = sorted(k for k in excluidos if k not in conocidos)
    dobles = sorted({k for k in excluidos if excluidos.count(k) > 1} | set(excluidos) & {clave(d) for d in decisiones['incluir']})
    if sobran or dobles or {e['motivo'] for e in decisiones['excluir']} - set(MOTIVOS):
        raise ErrorExtraccion(f'exclusiones que ninguna fuente trae: {sobran}; repetidas o también incluidas: {dobles}; o con un motivo desconocido')


def comprobar_referencias(decisiones, destino):
    """Una evidencia codigo_proyecto apunta a una línea que contiene el build mínimo declarado."""
    for d in decisiones['incluir']:
        e = d.get('build', {}).get('evidencia', {})
        if e.get('fuente') == 'codigo_proyecto':
            proyecto, archivo, linea = e['referencia'].split(':')
            with open(fuentes.larga(os.path.join(destino, proyecto, *archivo.split('/'))), encoding='utf-8-sig') as f:
                texto = f.read().splitlines()[int(linea) - 1]
            if str(d['build']['rangos'][0]['minimo']) not in texto:
                raise ErrorExtraccion(f'{e["referencia"]} no dice el build {d["build"]["rangos"][0]["minimo"]}')


def palabras(texto):
    return re.findall(r'\w+', texto.lower())


def textos_copiados(textos, destino, ids):
    """Claves de textos que comparten PALABRAS_IGUALES o más palabras seguidas con algún archivo de las fuentes.

    Límite (M-02 de T-010): solo ve la copia literal en el mismo idioma. No ve una traducción ni una paráfrasis, y
    casi todas las fuentes están en inglés. Que un texto sea propio lo asegura escribirlo desde el efecto, sin la
    fuente a la vista, y la revisión de R."""
    n = PALABRAS_IGUALES
    propios = collections.defaultdict(set)
    for k, t in textos.items():
        p = palabras(t)
        for i in range(len(p) - n + 1):
            propios[tuple(p[i:i + n])].add(k)
    malas = set()
    for i in ids:
        clon = os.path.join(destino, i)
        for ruta in fuentes.leer_contenido(clon)[0]:
            with open(fuentes.larga(os.path.join(clon, *ruta.split('/'))), 'rb') as f:
                datos = f.read()
            p = palabras(datos.decode('utf-16' if datos[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8', 'replace'))
            for j in range(len(p) - n + 1):
                malas |= propios.get(tuple(p[j:j + n]), set())
    return sorted(malas)


# --- informe ---------------------------------------------------------------------------------------

def informe(atomos, textos, normalizados, decisiones, hash_lote):
    proyectos = {a['id']: {f['proyecto'] for f in a['procedencia'] if 'proyecto' in f} for a in atomos}
    microsoft = {a['id']: {f['respalda'] for f in a['procedencia'] if 'respalda' in f} for a in atomos}
    grado = {i: 'cambio' if 'cambio' in m else 'relacionado' if m else 'sin respaldo' for i, m in microsoft.items()}
    claves_por_fuente = {i: {clave(n['objetivo']) for c, n in normalizados if c['proyecto'] == i} for i in decisiones['fuentes']}
    claves_atomo = {a['id']: clave(a['objetivo']) for a in atomos}
    datos, n = datos_por_valor(normalizados), len(atomos)
    solo_ms = sum(not p for p in proyectos.values())
    s = ['# Cobertura de la extracción de registro (T-006 y T-011)', '',
         'Generado por `python -I herramientas/pipeline/extraer.py`: no se edita a mano. Lo que se publica, lo que se excluye y',
         'los textos se deciden en [`decisiones/registro.json`](decisiones/registro.json). El control de textos copiados solo',
         've frases iguales en el mismo idioma: no detecta traducciones. `bleachbit` no figura: limpia historiales, no ajusta.', '',
         '## Métricas', '', '| Métrica | Resultado |', '|---|--:|', f'| Átomos | {n} |',
         f'| Sobre valores de registro distintos | {len(set(claves_atomo.values()))} |',
         f'| En HKCU / HKLM | {sum(a["objetivo"]["colmena"] == "HKCU" for a in atomos)} / {sum(a["objetivo"]["colmena"] == "HKLM" for a in atomos)} |',
         f'| Respaldados por 2 o más proyectos | {sum(len(p) >= 2 for p in proyectos.values())} |',
         f'| Respaldados por 1 proyecto y Microsoft | {sum(len(p) == 1 for p in proyectos.values())} |',
         f'| Respaldados solo por Microsoft | {solo_ms} |']
    for g, t in (('cambio', 'Microsoft documenta el cambio exacto (RF-14)'), ('relacionado', 'Microsoft documenta la función, no este cambio exacto'),
                 ('sin respaldo', 'Sin documentación de Microsoft')):
        c = sum(v == g for v in grado.values())
        s.append(f'| {t} | {c} ({100 * c // n} %) |')
    s += [f'| SHA-256 de `catalogo/atomos/registro.json` | `{hash_lote}` |', '',
          '## Por fuente (regla R14)', '', '"Valores" cuenta los valores HKCU y HKLM distintos que la fuente cambia y se pudieron leer.', '',
          '| Fuente | Valores | En el catálogo | Átomos en los que figura |', '|---|--:|--:|--:|']
    for i, propias in claves_por_fuente.items():
        usadas = propias & {claves_atomo[a] for a, p in proyectos.items() if i in p}
        s.append(f'| {i} | {len(propias)} | {len(usadas)} | {sum(i in p for p in proyectos.values())} |')
    s += ['', '## Átomos', '', '| Id | Qué hace | Objetivo | Dato | Fuentes | Microsoft | Riesgo |', '|---|---|---|---|--:|---|---|']
    for a in sorted(atomos, key=lambda a: clave(a['objetivo']) + (str(a.get('valor')),)):
        o = a['objetivo']
        s.append(f'| `{a["id"]}` | {textos["atomo." + a["id"] + ".titulo"]} | `{o["colmena"]}\\{o["ruta"]}` → `{o["nombre"]}` | '
                 f'{a["tipo_dato"]} `{a["valor"]}` | {len(proyectos[a["id"]])} | {grado[a["id"]]} | {a["efectos"]["riesgo"]} |')
    automaticos = sin_decidir(normalizados, decisiones)
    cuenta = collections.Counter(e['motivo'] for e in decisiones['excluir'] for _ in e['valores']) + collections.Counter(automaticos.values())
    s += ['', '## Excluidos (P-24)', '', f'Grupos ya decididos por completo: {", ".join(decisiones["grupos_cerrados"])}. Cada valor de esos grupos está en el',
          'catálogo o en esta sección.', '', '| Motivo | Valores |', '|---|--:|']
    s += [f'| {MOTIVOS[m]} | {c} |' for m, c in sorted(cuenta.items(), key=lambda x: (-x[1], x[0]))]
    s += ['', '| Valor | Datos que ponen las fuentes | Motivo |', '|---|---|---|']
    filas = [(clave(v), v['ruta'], v['nombre'], MOTIVOS[e['motivo']] + ': ' + e['nota']) for e in decisiones['excluir'] for v in e['valores']]
    nombres = {clave(x['objetivo']): x['objetivo'] for _, x in normalizados}
    filas += [(k, nombres[k]['ruta'], nombres[k].get('nombre', '*'), MOTIVOS[m]) for k, m in automaticos.items()]
    for k, ruta, nombre, motivo in sorted(filas):
        vistos = '; '.join(f'`{d if len(d) < 40 else d[:36] + "…"}` ({len(p)})' for d, p in sorted(datos[k].items(), key=lambda x: (-len(x[1]), x[0])))
        s.append(f'| `{k[0]}\\{ruta}` → `{nombre}` | {vistos} | {motivo} |')
    pendientes = {k for k in datos if inventario.grupo(inventario.Op(*k))[0] == 'aplica'} - {f[0] for f in filas} - set(claves_atomo.values())
    s += ['', f'Quedan {len(pendientes)} valores que aplicarían a Windows 11 Pro x64, en los grupos que faltan; {sum(len(set().union(*datos[k].values())) >= 2 for k in pendientes)} están en dos o más fuentes.', '',
          '## Comparación del dato entre fuentes', '']
    distintos = {k: v for k, v in sorted(datos.items()) if k in set(claves_atomo.values()) and len(v) > 1}
    s += [f'De los valores publicados, en {len(distintos)} las fuentes ponen más de un dato. Entre paréntesis, cuántas fuentes:', '', '| Valor | Datos |', '|---|---|']
    s += [f'| `{k[0]}\\{k[1]}` → `{k[2]}` | ' + '; '.join(f'`{d}` ({len(p)})' for d, p in sorted(v.items(), key=lambda x: (-len(x[1]), x[0]))) + ' |' for k, v in distintos.items()]
    return '\n'.join(s) + '\n'


# --- corrida ---------------------------------------------------------------------------------------

def extraer(destino):
    """Todo el recorrido en memoria. Devuelve ({ruta: texto}, crudos, normalizados)."""
    lock_doc = canonico.leer(fuentes.LOCK)[0]
    errores = fuentes.validar_lock(lock_doc, fuentes.auditadas())
    if errores:
        raise ErrorExtraccion('lock inválido: ' + '; '.join(errores))
    lock = {f['id']: f for f in lock_doc['fuentes']}
    auditoria = {p['id']: p for p in canonico.leer(fuentes.LICENCIAS)[0]['proyectos']}
    decisiones = canonico.leer(DECISIONES)[0]
    crudos = []
    for i in decisiones['fuentes']:
        clon = os.path.join(destino, i)
        dif = fuentes.revisar(clon, lock[i])
        if dif:
            raise ErrorExtraccion(f'{i} no coincide con el lock: {dif[0]}. Correr herramientas/pipeline/fuentes.py')
        crudos += (lectores.LECTORES.get(i) or lectores_texto.LECTORES[i])(clon)
    todos = [(c, normalizar(c)) for c in crudos]
    propios = [(c, n) for c, n in todos if n['objetivo']['colmena'] in ('HKCU', 'HKLM')]
    comprobar_decisiones(propios, decisiones)
    comprobar_referencias(decisiones, destino)
    atomos, textos = armar(propios, decisiones, lock, auditoria)
    version = canonico.leer(os.path.join(RAIZ, 'catalogo', 'esquema', 'lote.schema.json'))[0]['x-version']
    lote = canonico.archivo({'formato': 'lote-atomos', 'tipo': 'registro', 'version_esquema': version, 'atomos': atomos})
    doc_textos = canonico.leer(TEXTOS)[0]
    doc_textos['textos'] = {**{k: v for k, v in doc_textos['textos'].items() if not k.startswith('atomo.reg-')}, **textos}
    copiados = textos_copiados(doc_textos['textos'], destino, decisiones['fuentes'])  # también temas y características
    if copiados:
        raise ErrorExtraccion(f'textos con {PALABRAS_IGUALES} o más palabras seguidas iguales a una fuente: {copiados}')
    hash_lote = hashlib.sha256(lote.encode('utf-8')).hexdigest()
    salidas = {LOTE: lote, TEXTOS: canonico.archivo(doc_textos), INFORME: informe(atomos, textos, propios, decisiones, hash_lote)}
    return salidas, crudos, [n for _, n in todos]


def escribir(ruta, texto):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, 'w', encoding='utf-8', newline='\n') as f:
        f.write(texto)


def main(argv):
    for s in (sys.stdout, sys.stderr):
        s.reconfigure(encoding='utf-8', errors='backslashreplace')
    p = argparse.ArgumentParser(description='Genera los átomos de registro.')
    p.add_argument('--destino', default=fuentes.DESTINO, help='carpeta de los clones')
    p.add_argument('--verificar', action='store_true', help='no escribir; salir 1 si algo cambiaría')
    p.add_argument('--intermedios', action='store_true', help='dejar crudo y normalizado en salida/')
    a = p.parse_args(argv)
    try:
        salidas, crudos, normalizados = extraer(a.destino)
    except (ErrorExtraccion, lectores.ErrorLectura) as e:
        print(f'ERROR: {e}', file=sys.stderr)
        return 2
    if a.intermedios:
        for nombre, datos in (('crudo', crudos), ('normalizado', normalizados)):
            escribir(os.path.join(RAIZ, 'salida', f'registro-{nombre}.json'), canonico.archivo(datos))
    cambian = []
    for ruta, texto in salidas.items():
        actual = None
        if os.path.exists(ruta):
            with open(ruta, 'rb') as f:
                actual = f.read()
        if actual != texto.encode('utf-8'):
            cambian.append(os.path.relpath(ruta, RAIZ).replace(os.sep, '/'))
            if not a.verificar:
                escribir(ruta, texto)
        print(f'{hashlib.sha256(texto.encode("utf-8")).hexdigest()}  {os.path.relpath(ruta, RAIZ).replace(os.sep, "/")}')
    # La versión del catálogo no se decide acá: se cambia con herramientas/contrato/manifiesto.py --version
    previo = canonico.leer(manifiesto.RUTA)[0]
    nuevo = manifiesto.construir(previo['version_catalogo'], previo['version_esquema'])
    if nuevo != previo:
        cambian.append('catalogo/manifiesto.json')
        if not a.verificar:
            canonico.escribir(manifiesto.RUTA, nuevo)
    print(('cambiarían: ' if a.verificar else 'escritos: ') + (', '.join(cambian) or 'ninguno'))
    print('RESULTADO: ' + ('FALLA' if a.verificar and cambian else 'OK'))
    return 1 if a.verificar and cambian else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
