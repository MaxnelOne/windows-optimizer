"""Forma canónica de JSON (ADR 0003).

- compacta(): bytes que se hashean. Claves ordenadas por punto de código, sin espacios, UTF-8 sin
  escapar lo que no sea ASCII, solo los escapes obligatorios de JSON. Prohíbe números con decimales.
- archivo(): texto de un archivo del catálogo. Igual que compacta pero con sangría de 2 espacios,
  fin de línea LF y salto de línea final. Mismo contenido => mismos bytes.
"""
import json

_MINUS = str.maketrans('ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz')


def minus_ascii(texto):
    """Pasa A-Z a a-z y deja todo lo demás igual (no depende del idioma ni de Unicode)."""
    return texto.translate(_MINUS)


def _sin_decimales(x, ruta='$'):
    if isinstance(x, float):
        raise ValueError(f'número con decimales en {ruta}: el contrato solo admite enteros')
    if isinstance(x, dict):
        for k, v in x.items():
            _sin_decimales(v, f'{ruta}.{k}')
    elif isinstance(x, list):
        for i, v in enumerate(x):
            _sin_decimales(v, f'{ruta}[{i}]')


def compacta(obj):
    _sin_decimales(obj)
    return json.dumps(obj, ensure_ascii=False, separators=(',', ':'), sort_keys=True).encode('utf-8')


def archivo(obj):
    _sin_decimales(obj)
    return json.dumps(obj, ensure_ascii=False, indent=2, sort_keys=True) + '\n'


def leer(ruta):
    """Lee JSON UTF-8 (sin BOM). Devuelve (objeto, texto)."""
    with open(ruta, 'rb') as f:
        crudo = f.read()
    if crudo.startswith(b'\xef\xbb\xbf'):
        raise ValueError(f'{ruta}: tiene BOM; el contrato exige UTF-8 sin BOM')
    texto = crudo.decode('utf-8')
    return json.loads(texto), texto


def escribir(ruta, obj):
    with open(ruta, 'w', encoding='utf-8', newline='\n') as f:
        f.write(archivo(obj))
