"""Id determinista de un átomo (ADR 0003).

  nucleo  = {tipo, accion, objetivo normalizado, valor normalizado (si hay), tipo_dato (si hay)}
  id      = PREFIJO[tipo] + '-' + sha256(compacta(nucleo))[:16]

Normalización:
  - objetivo: toda cadena (a cualquier profundidad) pasa a minúscula ASCII. Windows compara rutas de
    registro, nombres de servicio, tareas, paquetes, rutas de archivo, dominios y reglas sin distinguir
    mayúsculas, así que dos fuentes que difieren solo en mayúsculas producen el mismo id.
  - valor: se conserva tal cual (REG_SZ distingue mayúsculas), salvo
      * comando: CRLF y CR -> LF, se quitan espacios al final de cada línea y líneas vacías al
        principio y al final;
      * firewall crear_regla: los arreglos perfiles, puertos_remotos y direcciones_remotas se ordenan.
  - tipo, accion y tipo_dato (solo registro, D-06) van tal cual (son valores de lista cerrada).

clave_propiedad = (tipo, objetivo normalizado, propiedad que se toca): dos átomos con la misma clave y
distinto id dejan la misma propiedad de formas distintas, y deben declararse en conflicto. La
propiedad distingue, por ejemplo, el inicio de un servicio de su ejecución (H-10). comando no tiene
clave: su objetivo es solo el intérprete y no dice qué toca.

Los motores no recalculan ids: esto es solo para las herramientas del catálogo.

Uso:  python -I herramientas/contrato/idatomo.py <archivo.json>...   (imprime id calculado y declarado)
"""
import hashlib
import sys

if __package__ in (None, ''):
    import os
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from contrato import canonico  # noqa: E402
else:
    from . import canonico

PREFIJO = {
    'registro': 'reg', 'servicio': 'svc', 'tarea_programada': 'tsk', 'appx': 'apx',
    'caracteristica_opcional': 'opt', 'capacidad': 'cap', 'archivo': 'fil', 'hosts': 'hst',
    'firewall': 'fwl', 'dns': 'dns', 'defender': 'def', 'energia': 'pwr', 'arranque_bcd': 'bcd',
    'comando': 'cmd',
}


def _minusculas(x):
    if isinstance(x, str):
        return canonico.minus_ascii(x)
    if isinstance(x, dict):
        return {k: _minusculas(v) for k, v in x.items()}
    if isinstance(x, list):
        return [_minusculas(v) for v in x]
    return x


def normalizar_codigo(codigo):
    lineas = codigo.replace('\r\n', '\n').replace('\r', '\n').split('\n')
    lineas = [l.rstrip(' \t') for l in lineas]
    while lineas and lineas[0] == '':
        lineas.pop(0)
    while lineas and lineas[-1] == '':
        lineas.pop()
    return '\n'.join(lineas)


def _valor(atomo):
    v = atomo['valor']
    if atomo['tipo'] == 'comando' and isinstance(v, str):
        return normalizar_codigo(v)
    if atomo['tipo'] == 'firewall' and isinstance(v, dict):
        v = dict(v)
        for k in ('perfiles', 'puertos_remotos', 'direcciones_remotas'):
            if isinstance(v.get(k), list):
                v[k] = sorted(v[k])
        return v
    return v


def nucleo(atomo):
    n = {'tipo': atomo['tipo'], 'accion': atomo['accion'], 'objetivo': _minusculas(atomo['objetivo'])}
    if 'valor' in atomo:
        n['valor'] = _valor(atomo)
    if 'tipo_dato' in atomo:
        n['tipo_dato'] = atomo['tipo_dato']
    return n


def derivar_id(atomo):
    return PREFIJO[atomo['tipo']] + '-' + hashlib.sha256(canonico.compacta(nucleo(atomo))).hexdigest()[:16]


_PROPIEDAD = {
    ('servicio', 'establecer_inicio'): 'inicio', ('servicio', 'detener'): 'ejecucion',
    ('servicio', 'iniciar'): 'ejecucion', ('servicio', 'eliminar'): 'existencia',
}


def clave_propiedad(atomo):
    if atomo['tipo'] == 'comando':
        return None
    return canonico.compacta({'tipo': atomo['tipo'], 'objetivo': _minusculas(atomo['objetivo']),
                              'propiedad': _PROPIEDAD.get((atomo['tipo'], atomo['accion']), '')})


if __name__ == '__main__':
    for ruta in sys.argv[1:]:
        a, _ = canonico.leer(ruta)
        print(f'{derivar_id(a)}  declarado={a.get("id")}  {ruta}')
