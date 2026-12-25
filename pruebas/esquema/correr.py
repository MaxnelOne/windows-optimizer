"""Validador del contrato de datos. Un solo comando, desde la raíz del repo:

    python -I pruebas/esquema/correr.py

Hace, en orden:
  1. valida cada esquema contra el metaesquema JSON Schema 2020-12;
  2. mide la cobertura de descripciones de los esquemas;
  3. valida los ejemplos válidos (pruebas/esquema/validos/<clase>/) y los datos reales del catálogo
     (manifiesto, datos, i18n, atomos, agrupacion): esquema + reglas semánticas + forma canónica;
     todos tienen que pasar;
  4. corre los casos inválidos (pruebas/esquema/invalidos/<clase>.json): cada caso parte de un
     ejemplo válido, le aplica un parche JSON (RFC 6902: add, remove, replace) y tiene que fallar
     exactamente con las reglas que declara en 'espera';
  5. comprueba que cada regla (x-regla de los esquemas + reglas semánticas) tiene al menos un caso
     inválido, que cada tipo de átomo tiene al menos un ejemplo válido, y que REGLAS.md y
     vectores_id.json están al día;
  6. comprueba los vectores de comportamiento (pruebas/vectores/contrato/) contra la implementación
     de referencia (herramientas/contrato/referencia.py), y los de los átomos reales
     (pruebas/vectores/catalogo/), que además tienen que estar al día con el catálogo;
  7. cuenta cuántas reglas y campos entran en el congelado y cuántos son provisionales (x-estado).

Opciones:
  --escribir   regenera catalogo/esquema/REGLAS.md y pruebas/esquema/vectores_id.json
  --detalle    lista cada archivo y cada caso

Sale con código 0 solo si todas las métricas están en verde. Salida determinista.
"""
import copy
import glob
import hashlib
import json
import os
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(RAIZ, 'herramientas'))

from contrato import canonico, idatomo, manifiesto, semantica, vectores, vectores_catalogo  # noqa: E402
from contrato.esquemas import Esquemas  # noqa: E402

DIR = os.path.join(RAIZ, 'pruebas', 'esquema')
REGLAS_MD = os.path.join(RAIZ, 'catalogo', 'esquema', 'REGLAS.md')
VECTORES = os.path.join(DIR, 'vectores_id.json')
ARBOLES = os.path.join(DIR, 'arboles_de_prueba.json')
TITULOS = os.path.join(DIR, 'titulos_de_prueba.json')
DIFICILES = os.path.join(DIR, 'nucleos_dificiles.json')
DIR_VECTORES = os.path.join(RAIZ, 'pruebas', 'vectores', 'contrato')
PROCESOS = 6  # los vectores de los átomos reales se reparten en procesos; la salida no cambia
SIN_FORMATO = {'respaldo'}  # los respaldos los escriben los motores; no se exige forma canónica


def rel(p):
    return os.path.relpath(p, RAIZ).replace('\\', '/')


# ---------- parche JSON mínimo (RFC 6902: add, remove, replace) ----------
def _partes(puntero):
    if puntero == '':
        return []
    return [p.replace('~1', '/').replace('~0', '~') for p in puntero[1:].split('/')]


def parchear(doc, ops):
    doc = copy.deepcopy(doc)
    for op in ops:
        partes = _partes(op['path'])
        padre = doc
        for p in partes[:-1]:
            padre = padre[int(p)] if isinstance(padre, list) else padre[p]
        ult = partes[-1]
        if op['op'] == 'remove':
            if isinstance(padre, list):
                del padre[int(ult)]
            else:
                del padre[ult]
        elif op['op'] in ('add', 'replace'):
            if isinstance(padre, list):
                if ult == '-':
                    padre.append(op['value'])
                elif op['op'] == 'add':
                    padre.insert(int(ult), op['value'])
                else:
                    padre[int(ult)] = op['value']
            else:
                if op['op'] == 'replace' and ult not in padre:
                    raise KeyError(f'replace sobre {op["path"]} inexistente')
                padre[ult] = op['value']
        else:
            raise ValueError(f'op no soportada: {op["op"]}')
    return doc


# ---------- contexto ----------
class Contexto:
    def __init__(self, esq):
        self.esq = esq
        lic = canonico.leer(os.path.join(RAIZ, 'docs', 'licencias', 'fuentes.json'))[0]['proyectos']
        self.ids_licencias = [p['id'] for p in lic if p['permitido_tomar'].get('estado') == 'solo_hechos']
        propios = canonico.leer(os.path.join(RAIZ, 'catalogo', 'datos', 'proyectos.json'))[0]['proyectos']
        self.proyectos = {p['id'] for p in propios} & set(self.ids_licencias)
        defs = esq.docs['comun']['$defs']
        self.listas = {'error': {'error.' + canonico.minus_ascii(x) for x in defs['codigo_error']['enum']},
                       'ui': {'ui.filtro.' + canonico.minus_ascii(x) for x in defs['motivo_filtro']['enum']}}
        self.textos_ejemplo = canonico.leer(os.path.join(DIR, 'validos', 'textos', 'es-catalogo.json'))[0]['textos']
        self.atomos_validos = []  # (ruta_rel, doc)
        for f in sorted(glob.glob(os.path.join(DIR, 'validos', 'atomo', '*.json'))):
            self.atomos_validos.append((rel(f), canonico.leer(f)[0]))
        # claves de texto que usan los ejemplos válidos (para R-I18N-HUERFANA)
        self.agrupacion_ejemplo = canonico.leer(os.path.join(DIR, 'validos', 'agrupacion', 'ejemplo.json'))[0]
        self.claves_ejemplo = claves_usadas([a for _, a in self.atomos_validos],
                                            [canonico.leer(f)[0] for f in sorted(glob.glob(os.path.join(DIR, 'validos', 'agrupacion', '*.json')))],
                                            [canonico.leer(f)[0] for f in sorted(glob.glob(os.path.join(DIR, 'validos', 'ajustes', '*.json')))])

    def ids_validos(self):
        return {a['id'] for _, a in self.atomos_validos}

    def ids_reales(self):
        """ids de los lotes y de los archivos de ajustes del catálogo (ADR 0024)."""
        return {a['id'] for patron in ('atomos', 'ajustes') for f in glob.glob(os.path.join(RAIZ, 'catalogo', patron, '*.json'))
                for a in canonico.leer(f)[0]['atomos']}

    def atomos_reales(self):
        return {a['id']: a for f in glob.glob(os.path.join(RAIZ, 'catalogo', 'atomos', '*.json')) for a in canonico.leer(f)[0]['atomos']}


def claves_usadas(atomos, agrupaciones, ajustes=()):
    claves = set()
    for j in ajustes:
        claves |= {k for lista in semantica.textos_ajustes(j) for k in lista}
        atomos = list(atomos) + j['atomos']
    for a in atomos:
        claves |= {k for lista in semantica.textos_atomo(a) for k in lista}
    for g in agrupaciones:
        claves |= {k for lista in semantica.textos_agrupacion(g) for k in lista}
    return claves


def errores_documento(ctx, clase, doc, nombre, texto, textos_base, catalogo_atomos=None, referenciadas=None, lotes=None):
    """Errores de un documento. catalogo_atomos: lista (nombre, atomo) con la que se evalúa un átomo.
    lotes: {ruta: lote} que reemplaza a los del catálogo al evaluar un manifiesto."""
    errs = ctx.esq.validar(clase, doc)
    if errs:
        return errs
    sem = []
    if clase not in SIN_FORMATO and texto is not None and texto != canonico.archivo(doc):
        sem.append(('R-FORMATO', '/', 'el archivo no está en forma canónica'))
    if clase == 'atomo':
        cat = catalogo_atomos if catalogo_atomos is not None else [(nombre, doc)]
        sem += semantica.validar_atomos(cat, textos_base, ctx.proyectos).get(nombre, [])
    elif clase == 'lote':
        sem += semantica.validar_lote(doc, textos_base, ctx.proyectos, ctx.ids_reales() if nombre.startswith('catalogo/') else frozenset())
    elif clase == 'agrupacion':
        sem += semantica.validar_agrupacion(doc, ctx.ids_reales() if nombre.startswith('catalogo/') else ctx.ids_validos(), textos_base)
    elif clase == 'ajustes':
        if nombre.startswith('catalogo/'):
            agr = canonico.leer(os.path.join(RAIZ, 'catalogo', 'agrupacion', 'agrupacion.json'))[0]
            sem += semantica.validar_ajustes(doc, agr, ctx.atomos_reales(), textos_base, ctx.proyectos)
        else:
            sem += semantica.validar_ajustes(doc, ctx.agrupacion_ejemplo, {a['id']: a for _, a in ctx.atomos_validos}, textos_base, ctx.proyectos)
    elif clase == 'respaldo':
        sem += semantica.validar_respaldo(doc)
    elif clase == 'ediciones':
        sem += semantica.validar_ediciones(doc)
    elif clase == 'proyectos':
        sem += semantica.validar_proyectos(doc, ctx.ids_licencias)
    elif clase == 'textos':
        sem += semantica.validar_textos(doc, referenciadas, ctx.listas)
    elif clase == 'manifiesto':
        if lotes is None:
            lotes = {'atomos/' + os.path.basename(f): canonico.leer(f)[0] for f in glob.glob(os.path.join(RAIZ, 'catalogo', 'atomos', '*.json'))}
        sem += semantica.validar_manifiesto(doc, manifiesto.construir(doc['version_catalogo'], ctx.esq.versiones()['manifiesto']), ctx.esq.es_provisional, lotes)
    return sorted(set(sem))


def documentos_validos(ctx):
    """Lista de (clase, ruta_rel, doc, texto, textos_base, referenciadas) de ejemplos válidos y datos reales."""
    salida = []
    for clase in ('atomo', 'lote', 'agrupacion', 'ajustes', 'respaldo', 'textos'):
        for f in sorted(glob.glob(os.path.join(DIR, 'validos', clase, '*.json'))):
            doc, texto = canonico.leer(f)
            salida.append((clase, rel(f), doc, texto, ctx.textos_ejemplo, ctx.claves_ejemplo))
    textos_reales = canonico.leer(os.path.join(RAIZ, 'catalogo', 'i18n', 'es', 'catalogo.json'))[0]['textos']
    lotes = sorted(glob.glob(os.path.join(RAIZ, 'catalogo', 'atomos', '*.json')))
    agrups = sorted(glob.glob(os.path.join(RAIZ, 'catalogo', 'agrupacion', '*.json')))
    ajus = sorted(glob.glob(os.path.join(RAIZ, 'catalogo', 'ajustes', '*.json')))
    claves_reales = claves_usadas([a for f in lotes for a in canonico.leer(f)[0]['atomos']], [canonico.leer(f)[0] for f in agrups],
                                  [canonico.leer(f)[0] for f in ajus])
    reales = [('manifiesto', 'catalogo/manifiesto.json'), ('ediciones', 'catalogo/datos/ediciones.json'), ('proyectos', 'catalogo/datos/proyectos.json')]
    reales += [('textos', rel(f)) for f in sorted(glob.glob(os.path.join(RAIZ, 'catalogo', 'i18n', '*', '*.json')))]
    reales += [('lote', rel(f)) for f in lotes]
    reales += [('agrupacion', rel(f)) for f in agrups]
    reales += [('ajustes', rel(f)) for f in ajus]
    for clase, r in reales:
        doc, texto = canonico.leer(os.path.join(RAIZ, r))
        salida.append((clase, r, doc, texto, textos_reales, claves_reales))
    return salida


def correr_casos(ctx):
    """Devuelve lista de (clase, caso, espera, obtenido, ok)."""
    res = []
    for f in sorted(glob.glob(os.path.join(DIR, 'invalidos', '*.json'))):
        lote, _ = canonico.leer(f)
        clase = lote['clase']
        for caso in lote['casos']:
            base_rel = 'pruebas/esquema/' + caso['base']
            base, _ = canonico.leer(os.path.join(RAIZ, base_rel))
            doc = parchear(base, caso['parche'])
            if caso.get('recalcular_id'):
                doc['id'] = idatomo.derivar_id(doc)
            texto = json.dumps(doc, ensure_ascii=False) if caso.get('texto_no_canonico') else canonico.archivo(doc)
            textos = ctx.textos_ejemplo
            if caso.get('recalcular_id'):  # el id cambió: sus textos también, y eso no es lo que se prueba
                textos = set(textos) | set(semantica.textos_atomo(doc)[0])
            lotes = {k: canonico.leer(os.path.join(DIR, v))[0] for k, v in caso['lotes'].items()} if 'lotes' in caso else None
            cat = None
            if clase == 'atomo':
                cat = [(n, a) for n, a in ctx.atomos_validos if n != base_rel] + [(base_rel, doc)]
                cat.sort(key=lambda x: x[0])
            obtenido = errores_documento(ctx, clase, doc, base_rel, texto, textos, cat, ctx.claves_ejemplo, lotes)
            reglas = sorted({e[0] for e in obtenido})
            espera = sorted(set(caso['espera']))
            res.append((clase, caso['caso'], espera, reglas, obtenido, reglas == espera))
    return res


def estado_general(esq):
    return 'congelado' if set(esq.estados().values()) == {'congelado'} else 'candidato'


def generar_reglas_md(esq):
    lineas = ['# Reglas del contrato', '',
              'Generado por `python -I pruebas/esquema/correr.py --escribir`. No editar a mano.', '',
              'Cada regla tiene id estable. Las de esquema están en la anotación `x-regla` del subesquema;',
              'las semánticas, en `herramientas/contrato/semantica.py`. Cada una tiene al menos un caso inválido',
              'en `pruebas/esquema/invalidos/`.', '',
              'Una regla **provisional** solo alcanza a tipos o acciones que todavía no se congelan (ADR 0008);',
              'puede cambiar sin subir la versión MAYOR.', '',
              '| Regla | Dónde | Estado | Qué exige |', '|---|---|---|---|']
    filas = [(r, f'esquema `{c}`', esq.estado_regla[r], com) for r, (c, com) in esq.reglas.items()]
    filas += [(r, 'semántica', 'provisional' if r in semantica.PROVISIONALES else estado_general(esq), d) for r, d in semantica.REGLAS.items()]
    for r, donde, estado, que in sorted(filas):
        lineas.append(f'| {r} | {donde} | {estado} | {que.replace("|", "/")} |')
    return '\n'.join(lineas) + '\n'


def generar_vectores(ctx):
    vec = []
    dificiles = canonico.leer(DIFICILES)[0]['nucleos']
    for n, a in ctx.atomos_validos + [(rel(DIFICILES) + '#' + d['nombre'], d['atomo']) for d in dificiles]:
        nuc = idatomo.nucleo(a)
        comp = canonico.compacta(nuc)
        vec.append({'origen': n, 'nucleo_canonico': comp.decode('utf-8'), 'sha256': hashlib.sha256(comp).hexdigest(), 'id': idatomo.derivar_id(a)})
    return {'formato': 'vectores-id', 'version_esquema': '1.0.0', 'vectores': sorted(vec, key=lambda v: v['origen'])}


def main(argv):
    sys.stdout.reconfigure(encoding="utf-8")
    detalle = '--detalle' in argv
    esq = Esquemas()
    ctx = Contexto(esq)
    if '--escribir' in argv:
        with open(REGLAS_MD, 'w', encoding='utf-8', newline='\n') as f:
            f.write(generar_reglas_md(esq))
        canonico.escribir(VECTORES, generar_vectores(ctx))
        print('escritos:', rel(REGLAS_MD), rel(VECTORES))

    fallas = []
    print('== Contrato de datos: validación ==')
    print('versiones de esquema:', ', '.join(f'{c} {v}' for c, v in sorted(esq.versiones().items())))

    meta = esq.metaerrores()
    print(f'[1] esquemas contra metaesquema 2020-12: {len(esq.docs)} esquemas, {len(meta)} errores')
    fallas += [f'metaesquema: {m}' for m in meta]

    total, faltan, campos_prov = esq.cobertura_descripciones()
    print(f'[2] campos con descripción: {total - len(faltan)}/{total}')
    fallas += [f'sin descripción: {x}' for x in faltan]

    validos = documentos_validos(ctx)
    cat_ejemplos = [(n, a) for n, a in ctx.atomos_validos]
    ok_val = 0
    for clase, r, doc, texto, textos, referenciadas in validos:
        cat = cat_ejemplos if clase == 'atomo' else None
        errs = errores_documento(ctx, clase, doc, r, texto, textos, cat, referenciadas)
        if errs:
            fallas += [f'válido que falla: {r}: {e}' for e in errs]
        else:
            ok_val += 1
        if detalle:
            print(f'    {"ok " if not errs else "MAL"} {clase:10} {r}')
    print(f'[3] documentos válidos que pasan: {ok_val}/{len(validos)}')

    agrupados = {x for clase, r, doc, *_ in validos if clase == 'agrupacion' and r.startswith('catalogo/') for c in doc['caracteristicas'] for x in c['atomos']}
    # los átomos de un archivo de ajustes se alcanzan desde el ajuste de su opción (ADR 0024)
    agrupados |= {x for clase, r, doc, *_ in validos if clase == 'ajustes' and r.startswith('catalogo/') for j in doc['ajustes'] for v in j['valores'] for x in v['atomos']}
    sueltos = sorted(ctx.ids_reales() - agrupados)
    print(f'[3b] átomos del catálogo alcanzables desde un tema: {len(ctx.ids_reales()) - len(sueltos)}/{len(ctx.ids_reales())}')
    fallas += [f'átomo sin característica: {i}' for i in sueltos]
    arbol = [x for clase, r, doc, *_ in validos if clase == 'agrupacion' and r.startswith('catalogo/') for x in semantica.arbol_del_catalogo(doc)]
    print(f'[3c] problemas en el árbol de grupos del catálogo (ADR 0017): {len(arbol)}')
    fallas += arbol
    arboles = canonico.leer(ARBOLES)[0]['casos']
    mal = [(c['caso'], c['espera'], sal) for c in arboles for sal in [semantica.arbol_del_catalogo(c['agrupacion'])] if sal != c['espera']]
    print(f'[3d] árboles de prueba con el resultado esperado (ADR 0017): {len(arboles) - len(mal)}/{len(arboles)}')
    fallas += [f'árbol {n}: espera {e}, obtuvo {o}' for n, e, o in mal]
    publicados = {k: v for clase, r, doc, *_ in validos if clase == 'textos' and r.startswith('catalogo/i18n/es/') for k, v in doc['textos'].items()}
    agr_real = canonico.leer(os.path.join(RAIZ, 'catalogo', 'agrupacion', 'agrupacion.json'))[0]
    ajustes_reales = [j for f in vectores_catalogo.AJUSTES for j in canonico.leer(f)[0]['ajustes']]
    confusos = semantica.titulos_confusos(publicados) + semantica.titulos_de_ajustes(publicados, agr_real) \
        + semantica.estados_de_interruptores(ajustes_reales, publicados) \
        + semantica.citas_de_titulos_viejos(ajustes_reales, publicados)
    cuantos = sum(k.endswith('.titulo') and k.startswith(('atomo.', 'caracteristica.')) for k in publicados)
    print(f'[3e] títulos que no se leen como pregunta de sí o no (RF-21): {len(confusos)} problemas en {cuantos} opciones y átomos')
    fallas += confusos + ([] if cuantos else ['sin títulos para revisar'])
    titulos = canonico.leer(TITULOS)[0]['casos']
    mal = [(c['caso'], c['espera'], sal) for c in titulos for sal in [semantica.titulos_confusos(c['textos'])] if sal != c['espera']]
    print(f'[3f] títulos de prueba con el resultado esperado (RF-21): {len(titulos) - len(mal)}/{len(titulos)}')
    fallas += [f'título {n}: espera {e}, obtuvo {o}' for n, e, o in mal]

    casos = correr_casos(ctx)
    ok_inv = sum(1 for c in casos if c[5])
    for clase, caso, espera, reglas, obtenido, ok in casos:
        if detalle or not ok:
            print(f'    {"ok " if ok else "MAL"} {clase}:{caso} espera={espera} obtuvo={reglas}')
        if not ok:
            for e in obtenido:
                print(f'        {e}')
            fallas.append(f'inválido {clase}:{caso}: espera {espera}, obtuvo {reglas}')
    print(f'[4] casos inválidos que fallan por el motivo esperado: {ok_inv}/{len(casos)}')
    sin_regla = sorted({r for c in casos for r in c[3] if r.startswith('SIN-REGLA')})
    if sin_regla:
        fallas.append(f'errores sin regla: {sin_regla}')

    todas = set(esq.reglas) | set(semantica.REGLAS)
    cubiertas = {r for c in casos for r in c[2]}
    desconocidas = sorted(cubiertas - todas)
    sin_caso = sorted(todas - cubiertas)
    print(f'[5] reglas con al menos un caso inválido: {len(todas) - len(sin_caso)}/{len(todas)} '
          f'({len(esq.reglas)} de esquema + {len(semantica.REGLAS)} semánticas)')
    fallas += [f'regla sin caso inválido: {r}' for r in sin_caso]
    fallas += [f'caso que espera una regla inexistente: {r}' for r in desconocidas]

    tipos = esq.enum_tipos()
    por_tipo = {t: sum(1 for _, a in ctx.atomos_validos if a['tipo'] == t) for t in tipos}
    con = sum(1 for t in tipos if por_tipo[t] > 0)
    print(f'[6] tipos de átomo con ejemplo válido: {con}/{len(tipos)}  ' + ' '.join(f'{t}={n}' for t, n in por_tipo.items()))
    fallas += [f'tipo sin ejemplo: {t}' for t in tipos if por_tipo[t] == 0]

    al_dia_reglas = os.path.exists(REGLAS_MD) and open(REGLAS_MD, encoding='utf-8').read() == generar_reglas_md(esq)
    al_dia_vec = os.path.exists(VECTORES) and canonico.leer(VECTORES)[1] == canonico.archivo(generar_vectores(ctx))
    print(f'[7] REGLAS.md al día: {"sí" if al_dia_reglas else "NO"}; vectores_id.json al día: {"sí" if al_dia_vec else "NO"}')
    if not al_dia_reglas:
        fallas.append('REGLAS.md desactualizado: correr con --escribir')
    if not al_dia_vec:
        fallas.append('vectores_id.json desactualizado: correr con --escribir')

    filas, problemas = vectores.correr(DIR_VECTORES, esq)
    bien = sum(1 for f in filas if f[3] == f[4])
    print(f'[8] vectores de comportamiento: {bien}/{len(filas)} en {len({f[0] for f in filas})} archivos; de ellos, {sum(f[0].startswith("provisional-") for f in filas)} provisionales')
    fallas += problemas
    for archivo, caso, hallazgo, obtenido, esperado in filas:
        if detalle:
            print(f'    {"ok " if obtenido == esperado else "MAL"} {archivo}:{caso} {hallazgo}')
        if obtenido != esperado:
            fallas.append(f'vector {archivo}:{caso}: esperado {esperado}, obtenido {obtenido}')

    reales, problemas = vectores.correr(vectores_catalogo.DESTINO, esq, procesos=PROCESOS)
    viejos = vectores_catalogo.desactualizados()
    ids = {a['id'] for a in [x for f in vectores_catalogo.LOTES + vectores_catalogo.AJUSTES for x in canonico.leer(f)[0]['atomos']]}
    con_vector = {i for i in ids if any(c.startswith(i) and o == e for _, c, _, o, e in reales)}
    print(f'[8b] vectores de los átomos reales: {sum(f[3] == f[4] for f in reales)}/{len(reales)}; átomos con vector: '
          f'{len(con_vector)}/{len(ids)}; al día: {"NO" if viejos else "sí"}')
    fallas += problemas + [f'átomo sin vector: {i}' for i in sorted(ids - con_vector)]
    fallas += [f'vector catalogo/{f[0]}:{f[1]}: esperado {f[4]}, obtenido {f[3]}' for f in reales if f[3] != f[4]]
    if viejos:
        fallas.append(f'vectores del catálogo desactualizados {viejos}: correr herramientas/contrato/vectores_catalogo.py')

    prov = esq.tipos_provisionales()
    reglas_prov = sum(1 for e in esq.estado_regla.values() if e == 'provisional') + len(semantica.PROVISIONALES)
    acciones = sorted(f'{t} / {a}' for t, a in esq.acciones_provisionales())
    print(f'[9] estado {estado_general(esq)}: {len(todas) - reglas_prov} reglas y {total - campos_prov} campos del núcleo y de '
          f'{", ".join(t for t in tipos if t not in prov)}; provisionales {reglas_prov} reglas y {campos_prov} campos de {len(prov)} tipos y de {", ".join(acciones)}')
    fallas += [f'x-estado: {e}' for e in esq.errores_de_estado()]

    print()
    if fallas:
        print(f'RESULTADO: FALLA ({len(fallas)} problemas)')
        for f in fallas:
            print('  -', f)
        return 1
    print('RESULTADO: OK')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
