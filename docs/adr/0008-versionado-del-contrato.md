# 0008. Versionado semántico de los esquemas

Estado: aceptado (fase A1).

## Contexto
Los motores PS y C# y las herramientas avanzan por separado. Hace falta saber cuándo un catálogo
nuevo rompe un motor viejo y cuándo un respaldo viejo sigue siendo restaurable.

## Decisión
- Cada esquema declara su versión en `x-version` (semver, empieza en 1.0.0). Cada documento de
  datos declara `version_esquema` (lote, agrupación, respaldo, ediciones, textos, proyectos).
- **MAYOR**: un documento válido antes puede dejar de serlo, o cambia el significado de algo
  (normalización del id, semántica de una fila del ADR 0004, codificación de valores).
- **MENOR**: solo agrega (campo opcional, tipo, acción, valor de enum, familia). Documentos viejos
  siguen valiendo.
- **PARCHE**: descripciones, comentarios, ejemplos; ninguna validación cambia.
- Motores: aceptan catálogos con la misma MAYOR; ignoran con aviso (`NO_SOPORTADO_EN_MOTOR`) tipos
  o acciones de una MENOR posterior que no conocen. Restauran respaldos de la misma MAYOR.
- Todos los esquemas suben juntos de versión por ahora (una sola versión del contrato), para no
  tener que razonar combinaciones.

## Alternativas
- Versión en el `$id`: obliga a cambiar todos los `$ref` en cada versión. Descartado.
- Sin versión: no hay forma de que un motor rechace un catálogo incompatible. Descartado.

## Consecuencias
- Todo cambio de esquema viene con su ADR (o actualiza uno) y con la subida de versión
  correspondiente en `x-version` de todos los esquemas y en los ejemplos.
