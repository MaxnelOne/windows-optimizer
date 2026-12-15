# Vectores de comportamiento del contrato

Casos con entrada y resultado esperado que fijan lo que los ADR 0004, 0006, 0007, 0008 y 0011 dicen en
prosa. Los comprueba la implementación de referencia (`herramientas/contrato/referencia.py`) cada vez
que corre `python -I pruebas/esquema/correr.py`, y los motores PowerShell y C# tienen que dar lo mismo.
Son inventados: no salen del catálogo real. Los de los átomos reales son de T-007.

## Formato común
`{formato, version_esquema, tema, adr, atomos?, casos: [{caso, hallazgo, …, espera}]}`. `atomos` da un
nombre a cada átomo y los casos usan ese nombre. Los átomos traen solo lo que los motores leen (sin
`procedencia`). `hallazgo` es el de `docs/revisiones/T-003.md` que el caso cierra.

| Archivo | `tema` | Entrada | `espera` |
|---|---|---|---|
| `lectura.json` | lectura | `tipo_dato` y `leido`, lo que entrega .NET (QWORD como cadena) | valor del contrato |
| `deteccion-registro.json` | deteccion | átomo, registro, usuario destino | estado de detección |
| `ida-y-vuelta-registro.json` | ida_y_vuelta | átomo, registro; opcional `cambios_externos` entre aplicar y revertir, y `confirma` | ver abajo |
| `reversion-varias.json` | reversion_varias | átomos que se aplican en orden y posiciones que se revierten | un intento por reversión |
| `filtro.json`, `compatibilidad.json` | filtro | `entorno`, `opciones`, `detecciones` | motivo por átomo; `null` si se muestra |
| `plan.json` | plan | `seleccion` de características; `agrupacion` está al final del archivo | `orden` y `arrastrados`, o `conflictos` |
| `interrupcion.json` | interrupcion | `[resultado guardado, detección actual]` por entrada | resultado al cerrar |
| `raiz-respaldos.json` | raiz | propiedades de la carpeta encontrada | `crear`, `usar` o `rechazar` |

## Registro simulado
`registro` es `{clave: {nombre: {tipo_dato, valor}}}`. La clave empieza con `HKLM`, `HKLM(32)` (vista de
32 bits) o `HKU\<sid>`; las claves intermedias existen aunque no se escriban. `fallas` marca una clave
`ilegible` (no se puede leer) o que `no_conserva` lo escrito sin dar error.

En `ida_y_vuelta`, `espera` lleva `resultado`, `error`, `estado_previo`, `registro_aplicado`,
`reversion` y `registro_final`. Si falta `registro_aplicado` o `registro_final`, el registro quedó
**igual que al empezar**: eso es lo que demuestra que revertir no deja restos. Si falta
`estado_previo`, el caso no lo afirma.
