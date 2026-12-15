"""Lectores por fuente: del texto de un clon a registros crudos (T-006).

Cada lector devuelve todos los cambios de registro que la fuente aplica, tal como están escritos, con archivo,
líneas y nombre técnico de la opción. No interpreta, no normaliza y no ejecuta nada. Lo que no entiende es un
error: un dato no puede perderse en silencio.

Registro crudo: {proyecto, archivo, linea: {desde, hasta}, opcion, clave, nombre, tipo, dato, accion}. `nombre`
es None cuando el cambio es sobre la clave entera y '' para el valor predeterminado; `dato` y `tipo` conservan la
escritura de la fuente.
"""
import json
import os
import re

from pipeline import fuentes


class ErrorLectura(Exception):
    """El archivo no tiene la forma esperada."""


def _texto(clon, archivo):
    with open(fuentes.larga(os.path.join(clon, *archivo.split('/'))), 'rb') as f:
        datos = f.read()
    return datos.decode('utf-16' if datos[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8-sig')


def _crudo(proyecto, archivo, desde, hasta, opcion, clave, nombre, accion, tipo=None, dato=None):
    return {'proyecto': proyecto, 'archivo': archivo, 'linea': {'desde': desde, 'hasta': hasta}, 'opcion': opcion,
            'clave': clave, 'nombre': nombre, 'accion': accion, 'tipo': tipo, 'dato': dato}


# --- winutil ---------------------------------------------------------------------------------------

def winutil(clon):
    """config/tweaks.json: opcion.registry[] = {Path, Name, Type, Value, OriginalValue}.

    Se toma Value. En los interruptores (los que traen DefaultState) se toman los dos estados, y en las listas
    (Values), todos los que ofrecen."""
    archivo = 'config/tweaks.json'
    texto = _texto(clon, archivo)
    # strict=False: el archivo trae saltos de línea crudos dentro de cadenas, que JSON no admite.
    entradas = [(opcion, r) for opcion, d in json.loads(texto, strict=False).items() for r in d.get('registry', [])]
    bloques = []  # líneas de cada entrada, en el orden del archivo
    lineas = texto.split('\n')
    for i, linea in enumerate(lineas):
        if re.match(r'\s*"Path":', linea):
            desde = next(j for j in range(i, -1, -1) if lineas[j].strip() == '{')
            hasta = next(j for j in range(i, len(lineas)) if lineas[j].strip() in ('}', '},'))
            bloques.append((desde + 1, hasta + 1, linea))
    if len(bloques) != len(entradas):
        raise ErrorLectura(f'winutil: {len(entradas)} entradas y {len(bloques)} bloques')
    salida = []
    for (opcion, r), (desde, hasta, linea) in zip(entradas, bloques):
        if json.dumps(r['Path']) not in linea:
            raise ErrorLectura(f'winutil: la línea {desde} no es de {opcion}')
        datos = list(r['Values'].values()) if 'Values' in r else [r['Value']]
        if 'DefaultState' in r:  # interruptor: apagado escribe OriginalValue, y es una opción tan válida como la otra
            datos.append(r['OriginalValue'])
        for dato in sorted(set(datos)):
            accion = 'eliminar_valor' if dato == '<RemoveEntry>' else 'establecer_valor'
            salida.append(_crudo('winutil', archivo, desde, hasta, opcion, r['Path'], r['Name'], accion, r['Type'], dato))
    return salida


# --- Win11Debloat ----------------------------------------------------------------------------------

def win11debloat(clon):
    """Regfiles/*.reg (sin Undo ni Sysprep). La opción es el nombre del archivo."""
    salida = []
    for nombre_archivo in sorted(os.listdir(os.path.join(clon, 'Regfiles'))):
        if nombre_archivo.endswith('.reg'):
            archivo = 'Regfiles/' + nombre_archivo
            salida += leer_reg('win11debloat', archivo, nombre_archivo[:-4], _texto(clon, archivo))
    return salida


def leer_reg(proyecto, archivo, opcion, texto):
    lineas = texto.splitlines()
    if not lineas or lineas[0].strip() != 'Windows Registry Editor Version 5.00':
        raise ErrorLectura(f'{archivo}: cabecera desconocida')
    salida, clave, i = [], None, 1
    while i < len(lineas):
        desde, linea = i + 1, lineas[i].strip()
        while linea.endswith('\\') and not linea.startswith('['):  # hex que sigue en la línea de abajo
            i += 1
            linea = linea[:-1] + lineas[i].strip()
        i += 1
        if not linea or linea.startswith(';'):
            continue
        if m := re.fullmatch(r'\[(-?)(.+)\]', linea):
            clave = m[2]
            # Una clave sin valores debajo se crea; con valores, se crea por escribirlos.
            salida.append(_crudo(proyecto, archivo, desde, i, opcion, clave, None, 'eliminar_clave' if m[1] else 'crear_clave'))
            if m[1]:
                clave = None
            continue
        m = re.fullmatch(r'(?:"((?:[^"\\]|\\.)*)"|@)\s*=\s*(.*?)\s*(?:;.*)?', linea)
        if not m or clave is None:
            raise ErrorLectura(f'{archivo}:{desde}: no se entiende {linea!r}')
        nombre = re.sub(r'\\(.)', r'\1', m[1] or '')
        if m[2] == '-':
            salida.append(_crudo(proyecto, archivo, desde, i, opcion, clave, nombre, 'eliminar_valor'))
        else:
            tipo, dato = ('sz', m[2]) if m[2].startswith('"') else m[2].split(':', 1)
            salida.append(_crudo(proyecto, archivo, desde, i, opcion, clave, nombre, 'establecer_valor', tipo, dato))
    con_valores = {r['clave'] for r in salida if r['nombre'] is not None}
    return [r for r in salida if not (r['accion'] == 'crear_clave' and r['clave'] in con_valores)]


# --- Bloatynosy ------------------------------------------------------------------------------------

def bloatynosy(clon):
    """Data/WinRules.ini y Plugins/Packs/*.ini: una sección por opción, con valores numerados."""
    salida = []
    for archivo in ['Data/WinRules.ini'] + ['Plugins/Packs/' + n for n in sorted(os.listdir(os.path.join(clon, 'Plugins', 'Packs')))
                                            if n.endswith('.ini')]:
        salida += leer_ini('bloatynosy', archivo, _texto(clon, archivo))
    return salida


def leer_ini(proyecto, archivo, texto):
    secciones = []
    for n, linea in enumerate(texto.splitlines(), 1):
        linea = re.sub(r'\s+;.*$', '', linea).strip()  # un comentario puede seguir a un valor
        if not linea or linea.startswith(';'):
            continue
        if linea.startswith('[') and linea.endswith(']'):
            secciones.append((linea[1:-1], {}))
        elif '=' in linea and secciones:
            campo, valor = linea.split('=', 1)
            secciones[-1][1][campo.strip()] = (n, valor.strip())
        else:
            raise ErrorLectura(f'{archivo}:{n}: no se entiende {linea!r}')
    salida = []
    for titulo, campos in secciones:
        numeros = [''] + [str(i) for i in range(2, 1 + len(campos))]
        for s in numeros:
            if 'ValueName' + s not in campos:
                break
            def campo(nombre, s=s):
                return campos.get(nombre + s) or campos.get(nombre)
            lineas = [campos[c + s][0] for c in ('Path', 'ValueName', 'ValueType', 'RecommendedValue') if c + s in campos]
            nombre = campos['ValueName' + s][1]
            dato = campos['RecommendedValue' + s][1]
            tipo = campo('ValueType')
            accion = {'<deletevalue>': 'eliminar_valor', '<delete>': 'eliminar_clave'}.get(dato.lower(), 'establecer_valor')
            # El título de la sección es texto visible: como opción va el primer nombre de valor (regla R4).
            salida.append(_crudo(proyecto, archivo, min(lineas), max(lineas), campos['ValueName'][1], campo('Path')[1],
                                 '' if nombre == '(Default)' else nombre, accion, tipo[1] if tipo else 'DWORD', dato))
    return salida


LECTORES = {'bloatynosy': bloatynosy, 'win11debloat': win11debloat, 'winutil': winutil}
