"""Codificación en bytes de los valores de registro (ADR 0004). Es uno a uno: cada par (tipo_dato,
valor) que admite el contrato tiene un solo crudo, y cada crudo, a lo sumo un par."""

NUMERO = {'REG_NONE': 0, 'REG_SZ': 1, 'REG_EXPAND_SZ': 2, 'REG_BINARY': 3, 'REG_DWORD': 4, 'REG_MULTI_SZ': 7, 'REG_QWORD': 11}
_NOMBRE = {n: t for t, n in NUMERO.items()}


def codificar(tipo_dato, valor):
    """{tipo, datos}: número de tipo de Windows y bytes en hexadecimal."""
    if tipo_dato in ('REG_SZ', 'REG_EXPAND_SZ'):
        datos = (valor + '\0').encode('utf-16-le')
    elif tipo_dato == 'REG_MULTI_SZ':
        datos = (''.join(s + '\0' for s in valor) + '\0').encode('utf-16-le')
    elif tipo_dato == 'REG_DWORD':
        datos = valor.to_bytes(4, 'little')
    elif tipo_dato == 'REG_QWORD':
        datos = int(valor).to_bytes(8, 'little')
    else:
        datos = bytes.fromhex(valor)
    return {'tipo': NUMERO[tipo_dato], 'datos': datos.hex()}


def legible(crudo):
    """{tipo_dato, valor} si codificarlo da exactamente crudo; {} si no hay forma legible exacta."""
    tipo, datos = _NOMBRE.get(crudo['tipo']), bytes.fromhex(crudo['datos'])
    if tipo in ('REG_NONE', 'REG_BINARY'):
        valor = datos.hex()
    elif tipo in ('REG_DWORD', 'REG_QWORD'):
        if len(datos) != (4 if tipo == 'REG_DWORD' else 8):
            return {}
        n = int.from_bytes(datos, 'little')
        valor = n if tipo == 'REG_DWORD' else str(n)
    elif tipo:
        try:
            texto = datos.decode('utf-16-le')
        except UnicodeDecodeError:  # cantidad impar de bytes o UTF-16 inválido
            return {}
        if tipo == 'REG_MULTI_SZ':
            valor = [] if texto == '\0' else texto[:-2].split('\0')
            if texto != '\0' and (not texto.endswith('\0\0') or '' in valor):
                return {}
        else:
            valor = texto[:-1]
            if not texto.endswith('\0') or '\0' in valor:
                return {}
    else:
        return {}
    return {'tipo_dato': tipo, 'valor': valor}
