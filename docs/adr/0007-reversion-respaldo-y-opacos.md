# 0007. Reversión, formato de respaldo compartido y átomos opacos

Estado: aceptado (fase A1).

## Contexto
Requisito: cada cambio se respalda y se puede revertir, y un respaldo hecho con un motor se
restaura con el otro. Algunos cambios no se pueden deshacer (borrar temporales, desaprovisionar un
paquete sin fuente) y algunos cambios de los proyectos solo existen como código.

## Decisión
**Reversión en el átomo** (`reversion`):
- `reversibilidad` reversible / irreversible / desconocida, con `motivo` de lista cerrada que
  depende de la reversibilidad (R-REV-MOTIVO):
  - reversible: `estado_previo_capturable`, `inverso_definido`, `codigo_reversion_provisto`;
  - irreversible: `datos_eliminados`, `paquete_sin_fuente`, `carga_quitada_de_imagen`,
    `efecto_fuera_del_equipo`, `sin_codigo_reversion`;
  - desconocida: `sin_analizar`, `depende_del_entorno`.
- `estrategia`: `restaurar_estado_previo` (lo normal para estructurados), `atomo_inverso` (con
  `atomo_inverso`, mismo objetivo), `codigo` (solo opacos, con `codigo`), `ninguna`.

**Respaldo** (`respaldo.schema.json`), registro de escritura anticipada:
1. Al empezar una sesión de aplicación el motor crea `<raiz>/<uuid>/respaldo.json` con
   `estado: en_curso`.
2. Por cada átomo, **antes** de tocar nada, agrega una entrada con `estado_previo` y
   `resultado: pendiente`, y escribe el archivo (escritura a archivo temporal + reemplazo).
3. Aplica, relee, y actualiza `resultado` (`aplicado`, `ya_estaba_aplicado`, `fallido` con
   `error`, `omitido`).
4. Al terminar, `estado: completo` (o `incompleto` si se canceló).
- Restaurar: entradas con resultado `aplicado` o `pendiente`, en orden inverso de `secuencia`; a
  cada una se le agrega `reversion` con el resultado y el motor que restauró.
- Autocontenido: guarda `objetivo_resuelto` (HKCU ya como HKU + SID, rutas expandidas), tipo,
  acción y, para opacos, la copia de `codigo_reversion`. No necesita el catálogo.
- Valores con la misma codificación que los átomos (DWORD entero, QWORD cadena, BINARY hex
  minúscula). Subárboles de registro en JSON (`arbol_registro`), no en `.reg`, para no depender
  del formato de `reg export`.
- Raíz: proceso elevado → `%ProgramData%\OptimizerRebuild\respaldos\` (ACL: Administradores y
  SYSTEM); sin elevar → `%LOCALAPPDATA%\OptimizerRebuild\respaldos\` del usuario destino. Copias de
  archivos en `<uuid>/archivos/`.
- Compatibilidad: un motor restaura cualquier respaldo con la misma versión MAYOR de esquema.
- Una sola sesión de aplicación o restauración por equipo: mutex con nombre
  `Global\OptimizerRebuild-Sesion`, el mismo en los dos motores.

**Opacos**: `tipo = comando` ⇔ `portabilidad = opaco` (R-PORT-COMANDO). Detección por `consulta`
o `no_detectable`; reversión por `codigo` o `ninguna`. Solo el motor PowerShell los ejecuta; el
motor C# los oculta. El objetivo de A2/A3 es que sean la menor cantidad posible (métrica).

## Alternativas
- Punto de restauración del sistema: no cubre todo, se puede desactivar, no es por átomo.
  Descartado (puede ofrecerse aparte).
- Exportar con `reg export`: formato de texto con codificación y escapes propios, más difícil de
  leer igual en PS y C#. Descartado.
- C# ejecutando opacos a través de PowerShell: rompe la idea de que C# no depende de PS y mezcla
  dos implementaciones de seguridad. Descartado por ahora (pregunta abierta).

## Consecuencias
- Los átomos irreversibles existen; la interfaz tiene que pedir confirmación explícita (pregunta
  abierta sobre si se muestran por defecto).
- La sesión A4 agrega vectores de restauración cruzada (respaldo PS → restaurar C# y viceversa).
