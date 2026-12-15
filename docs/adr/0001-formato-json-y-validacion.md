# 0001. Formato del contrato: JSON + JSON Schema 2020-12, validado con Python

Estado: aceptado (A1), actualizado en T-004 (H-25).

## Contexto
El mismo catálogo lo consumen un motor PowerShell 5.1 (sesión B) y una GUI en C# (sesión C). El
formato tiene que leerse sin dependencias en los dos, validarse de forma automática y producir la
misma salida byte a byte con la misma entrada.

## Decisión
- Todos los documentos del contrato son JSON, UTF-8 **sin BOM**, fin de línea LF.
- Los esquemas son JSON Schema **draft 2020-12**, en `catalogo/esquema/*.schema.json`, con `$id`
  `https://optimizer-rebuild.invalid/esquema/<nombre>.schema.json` (dominio `.invalid`: nunca se
  resuelve por red; los `$ref` entre esquemas son relativos).
- Los archivos del catálogo se escriben en **forma canónica** (`herramientas/contrato/canonico.py`):
  claves ordenadas por punto de código, sangría de 2 espacios, sin escapar caracteres no ASCII,
  salto de línea final. Regla R-FORMATO. Los respaldos, que escriben los motores, están exentos.
- **Solo enteros**: ningún número del contrato tiene decimales (evita diferencias de formato de
  coma flotante entre Python, PowerShell y .NET). REG_QWORD va como cadena decimal porque no cabe
  en un entero seguro de JSON.
- **Sin nulos**: un campo sin dato se omite. Como mucho 25 niveles de subclaves en un árbol de registro
  (R-COM-ARBOL-NIVELES), para quedar lejos de los límites de profundidad de PowerShell 5.1 y .NET.
- Las reglas condicionales se escriben con `if/then/else`, **nunca con `oneOf`/`anyOf` como
  discriminador**: así cada error apunta a una sola regla y los validadores de .NET dan los mismos
  errores.
- Cada restricción con nombre lleva la anotación `x-regla` (id estable) y un `$comment`. El
  validador atribuye cada error a la `x-regla` del subesquema donde falló o de su ancestro más
  cercano. Las reglas que JSON Schema no puede expresar están en
  `herramientas/contrato/semantica.py` con su id. `catalogo/esquema/REGLAS.md` se genera de ambas.
- Herramientas del catálogo (validador, A2 en adelante) en **Python 3.12** con dependencias fijadas
  en `herramientas/requirements.txt` (jsonschema 4.23.0). Se corren con `python -I`.
- Un solo comando valida todo: `python -I pruebas/esquema/correr.py`.

## Alternativas
- YAML: más legible, pero PowerShell 5.1 y .NET no lo leen sin módulos externos. Descartado.
- `oneOf` por tipo de átomo: los errores salen como "no coincide con ninguno de 14" y no dicen qué
  regla se rompió. Descartado.
- Validador en PowerShell: PS 5.1 no trae `Test-Json` y no hay validador 2020-12 sin dependencias.
  Descartado para las herramientas; el motor PS no necesita validar (confía en el catálogo publicado).
- Decimales permitidos: ningún dato de Windows que tocamos los necesita. Descartado.

## Consecuencias
- Agregar una regla exige agregar su `x-regla` (o su entrada en `semantica.REGLAS`), al menos un
  caso inválido y regenerar REGLAS.md (`correr.py --escribir`); si no, el validador falla.
- Los validadores estrictos que rechazan palabras clave desconocidas (p. ej. ajv strict) tienen que
  configurarse para aceptar `x-regla`, `x-version` y `x-estado`.
- Python es dependencia de desarrollo del catálogo, no del producto.
