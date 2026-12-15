"""Genera los átomos de registro del catálogo: fuentes -> crudo -> normalizado -> catálogo (T-006).

    python -I herramientas/pipeline/extraer.py                  (escribe el catálogo y el informe)
    python -I herramientas/pipeline/extraer.py --verificar      (no escribe; sale 1 si algo cambiaría)
    python -I herramientas/pipeline/extraer.py --intermedios    (además deja crudo y normalizado en salida/)

Entradas: los clones fijados en fuentes/fuentes.lock.json y fuentes/decisiones/registro-hkcu.json. Las fuentes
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
from pipeline import fuentes, lectores  # noqa: E402

RAIZ = fuentes.RAIZ
DECISIONES = os.path.join(RAIZ, 'fuentes', 'decisiones', 'registro-hkcu.json')
LOTE = os.path.join(RAIZ, 'catalogo', 'atomos', 'registro.json')
TEXTOS = os.path.join(RAIZ, 'catalogo', 'i18n', 'es', 'catalogo.json')
INFORME = os.path.join(RAIZ, 'fuentes', 'COBERTURA.md')
EXTRACTOR = {'nombre': 'registro', 'version': '1.0.0'}
MINIMO_FUENTES = 2
PALABRAS_IGUALES = 8  # umbral de docs/licencias/reglas-para-el-catalogo.md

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


def procedencia(registros, microsoft, lock, auditoria):
    salida = [{'clase_fuente': 'microsoft', 'clase': 'hecho', **m} for m in microsoft]
    for r in registros:
        salida.append({'clase_fuente': 'proyecto', 'clase': 'hecho', 'proyecto': r['proyecto'], 'commit': lock[r['proyecto']]['sha'],
                       'archivo': r['archivo'], 'linea': r['linea'], 'opcion': r['opcion'], 'extractor': EXTRACTOR,
                       'spdx': licencia(auditoria[r['proyecto']], r['archivo'])})
    return sorted(salida, key=lambda f: (f['clase_fuente'], f.get('proyecto', f.get('documento')), f.get('archivo', f.get('referencia')),
                                         f.get('linea', {}).get('desde', 0), f.get('opcion', f.get('identificador'))))


def clave(objetivo):
    """(ruta, nombre) para comparar sin distinguir mayúsculas."""
    return canonico.minus_ascii(objetivo['ruta']), canonico.minus_ascii(objetivo.get('nombre', '*'))


def armar(normalizados, decisiones, lock, auditoria):
    """(átomos ordenados, textos). normalizados: [(crudo, núcleo)] de la colmena pedida."""
    por_id = collections.defaultdict(list)
    for crudo, nucleo in normalizados:
        por_id[idatomo.derivar_id(nucleo)].append(crudo)
    desconocida = {'fuente': 'ninguna', 'nivel': 'desconocido'}
    atomos, textos = [], {}
    for d in decisiones['incluir']:
        atomo = {'tipo': 'registro', 'accion': d['accion'],
                 'objetivo': {'colmena': decisiones['colmena'], 'ruta': d['ruta'], 'nombre': d['nombre'], 'vista': 'nativa'}}
        atomo.update({k: d[k] for k in ('tipo_dato', 'valor') if k in d})
        atomo['id'] = idatomo.derivar_id(atomo)
        registros = por_id.get(atomo['id'], [])
        # Alcanza con que Microsoft documente el cambio exacto: es la fuente preferida (RF-14, I-03 de T-010).
        if len({r['proyecto'] for r in registros}) < MINIMO_FUENTES and not any(m['respalda'] == 'cambio' for m in d['microsoft']):
            raise ErrorExtraccion(f'{d["ruta"]}\\{d["nombre"]} = {d.get("valor")}: menos de {MINIMO_FUENTES} fuentes hacen este cambio y Microsoft no lo documenta')
        directiva = re.match(r'(?i)software\\(policies|microsoft\\windows\\currentversion\\policies)\\', d['ruta'])
        atomo.update({
            'alcance': 'usuario',
            'efectos': {'directiva': {'es_directiva': True, 'pisable_por': ['gpo_dominio', 'mdm']} if directiva else {'es_directiva': False},
                        'requiere': d['requiere'], 'riesgo': d['riesgo']},
            'relaciones': {'conflictos': [], 'depende_de': []},
            'requisitos': {'arquitecturas': {'evidencia': desconocida, 'incluye': ['*']},
                           'build': d.get('build', {'evidencia': desconocida}),
                           'ediciones': {'evidencia': desconocida, 'incluye': ['*']}},
            'reversion': {'estrategia': 'restaurar_estado_previo', 'motivo': 'estado_previo_capturable', 'reversibilidad': 'reversible'},
            'procedencia': procedencia(registros, d['microsoft'], lock, auditoria)})
        atomos.append(atomo)
        textos.update({f'atomo.{atomo["id"]}.{k}': v for k, v in d['textos'].items()})
    mismos = collections.defaultdict(list)
    for a in atomos:
        mismos[idatomo.clave_propiedad(a)].append(a['id'])
    for a in atomos:
        a['relaciones']['conflictos'] = sorted(set(mismos[idatomo.clave_propiedad(a)]) - {a['id']})
    if len({a['id'] for a in atomos}) != len(atomos):
        raise ErrorExtraccion('hay una decisión repetida')
    return sorted(atomos, key=lambda a: a['id']), textos


def comprobar_decisiones(normalizados, decisiones):
    """Todo valor que está en todas las fuentes tiene que tener decisión, y toda exclusión, un candidato."""
    fuentes_de = collections.defaultdict(set)
    for crudo, nucleo in normalizados:
        fuentes_de[clave(nucleo['objetivo'])].add(crudo['proyecto'])
    decididas = {clave(d) for d in decisiones['incluir'] + decisiones['excluir']}
    faltan = sorted(k for k, v in fuentes_de.items() if len(v) == len(decisiones['fuentes']) and k not in decididas)
    if faltan:
        raise ErrorExtraccion(f'valores de todas las fuentes sin decisión: {faltan}')
    sobran = sorted(clave(d) for d in decisiones['excluir'] if clave(d) not in fuentes_de)
    if sobran:
        raise ErrorExtraccion(f'exclusiones que ninguna fuente trae: {sobran}')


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

def comparar_datos(normalizados):
    """Valores de 2 o más fuentes en los que no hay ningún cambio que compartan todas."""
    grupos = collections.defaultdict(lambda: collections.defaultdict(set))
    for crudo, n in normalizados:
        forma = f'{n.get("tipo_dato", "")} {n["valor"]}' if 'valor' in n else n['accion']
        grupos[clave(n['objetivo'])][crudo['proyecto']].add(forma.strip())
    en_varias = {k: v for k, v in grupos.items() if len(v) >= 2}
    return len(grupos), len(en_varias), {k: v for k, v in sorted(en_varias.items()) if not set.intersection(*v.values())}


def informe(atomos, textos, normalizados, decisiones, hash_lote):
    ids = decisiones['fuentes']
    proyectos = {a['id']: {f['proyecto'] for f in a['procedencia'] if 'proyecto' in f} for a in atomos}
    microsoft = {a['id']: {f['respalda'] for f in a['procedencia'] if 'respalda' in f} for a in atomos}
    grado = {i: 'cambio' if 'cambio' in m else 'relacionado' if m else 'sin respaldo' for i, m in microsoft.items()}
    claves_por_fuente = {i: {clave(n['objetivo']) for c, n in normalizados if c['proyecto'] == i} for i in ids}
    claves_atomo = {a['id']: clave(a['objetivo']) for a in atomos}
    total, en_varias, conflictos = comparar_datos(normalizados)
    decididas = {clave(d) for d in decisiones['incluir'] + decisiones['excluir']}
    fuentes_de = collections.Counter(k for v in claves_por_fuente.values() for k in v)
    n = len(atomos)
    s = ['# Cobertura de la extracción de registro HKCU (T-006)', '',
         'Generado por `python -I herramientas/pipeline/extraer.py`: no se edita a mano. Lo que se publica, lo que se excluye y',
         'los textos se deciden en [`decisiones/registro-hkcu.json`](decisiones/registro-hkcu.json). El control de textos',
         'copiados solo ve frases iguales en el mismo idioma: no detecta traducciones.', '',
         '## Métricas', '', '| Métrica | Resultado |', '|---|--:|', f'| Átomos | {n} |',
         f'| Sobre valores de registro distintos | {len(set(claves_atomo.values()))} |']
    for k in range(len(ids), 1, -1):
        s.append(f'| Respaldados por {k} proyectos | {sum(len(p) == k for p in proyectos.values())} |')
    s.append(f'| Respaldados solo por Microsoft | {sum(not p for p in proyectos.values())} |')
    for g, t in (('cambio', 'Microsoft documenta el cambio exacto (RF-14)'), ('relacionado', 'Microsoft documenta la función, no este cambio exacto'),
                 ('sin respaldo', 'Sin documentación de Microsoft')):
        c = sum(v == g for v in grado.values())
        s.append(f'| {t} | {c} ({100 * c // n} %) |')
    s += [f'| SHA-256 de `catalogo/atomos/registro.json` | `{hash_lote}` |', '',
          '## Por fuente (regla R14)', '',
          '"Valores HKCU" cuenta claves y nombres distintos que la fuente cambia. "Único respaldo" son los átomos que no tienen otro',
          'proyecto ni el cambio exacto en Microsoft.', '',
          '| Fuente | Valores HKCU | En el catálogo | Cobertura | Átomos en los que figura | Único respaldo |', '|---|--:|--:|--:|--:|--:|']
    for i in ids:
        propias = claves_por_fuente[i]
        usadas = propias & {claves_atomo[a] for a, p in proyectos.items() if i in p}
        s.append(f'| {i} | {len(propias)} | {len(usadas)} | {100 * len(usadas) // len(propias)} % | {sum(i in p for p in proyectos.values())} | '
                 f'{sum(p == {i} and grado[a] != "cambio" for a, p in proyectos.items())} |')
    s += ['', '## Átomos', '', '| Id | Qué hace | Objetivo | Dato | Fuentes | Microsoft | Riesgo |', '|---|---|---|---|--:|---|---|']
    for a in sorted(atomos, key=lambda a: clave(a['objetivo']) + (str(a.get('valor')),)):
        s.append(f'| `{a["id"]}` | {textos["atomo." + a["id"] + ".titulo"]} | `{a["objetivo"]["ruta"]}` → `{a["objetivo"]["nombre"]}` | '
                 f'{a["tipo_dato"]} `{a["valor"]}` | {len(proyectos[a["id"]])} | {grado[a["id"]]} | {a["efectos"]["riesgo"]} |')
    s += ['', '## Excluidos', '', '| Valor | Motivo |', '|---|---|']
    s += [f'| `{d["ruta"]}` → `{d["nombre"]}` | {d["motivo"]} |' for d in decisiones['excluir']]
    pendientes = {k: v for k, v in fuentes_de.items() if k not in decididas}
    s += ['', f'Quedan {len(pendientes)} valores sin decidir, para las próximas rebanadas: {sum(v >= 2 for v in pendientes.values())} están en dos',
          f'fuentes y {sum(v == 1 for v in pendientes.values())} en una sola. Se exige decisión solo sobre los que están en las {len(ids)}.', '',
          '## Comparación del dato entre fuentes', '',
          f'De {total} valores distintos, {en_varias} están en dos o más fuentes. En {en_varias - len(conflictos)} hay al menos un cambio que hacen igual',
          f'todas las que lo tocan. Estos {len(conflictos)} no coinciden:', '', '| Valor | ' + ' | '.join(ids) + ' |', '|---|' + '---|' * len(ids)]
    for (ruta, nombre), v in conflictos.items():
        s.append(f'| `{ruta}` → `{nombre}` | ' + ' | '.join(' / '.join(sorted(v.get(i, {'—'}))) for i in ids) + ' |')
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
        crudos += lectores.LECTORES[i](clon)
    todos = [(c, normalizar(c)) for c in crudos]
    propios = [(c, n) for c, n in todos if n['objetivo']['colmena'] == decisiones['colmena']]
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
    p = argparse.ArgumentParser(description='Genera los átomos de registro HKCU.')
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
