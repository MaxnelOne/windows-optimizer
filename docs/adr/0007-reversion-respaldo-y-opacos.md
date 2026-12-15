# 0007. Reversión, formato de respaldo compartido y átomos opacos

Estado: aceptado (A1), reescrito en T-004 (H-01, H-03, H-04, H-12, H-13, H-15, H-25, H-28, S-04).

## Contexto
Cada cambio se respalda y se puede revertir, y un respaldo hecho con un motor se restaura con el otro.
La revisión encontró que revertir dejaba claves creadas, que el respaldo no podía contar lo que salió
mal, que hacía falta el catálogo para restaurar y que un programa sin permisos podía editarlo.

## Decisión
**Reversión en el átomo** (`reversion`):
- `reversibilidad` con `motivo` de lista cerrada (R-REV-MOTIVO). Reversible:
  `estado_previo_capturable`, `codigo_reversion_provisto`. Irreversible: `datos_eliminados`,
  `paquete_sin_fuente`, `carga_quitada_de_imagen`, `efecto_fuera_del_equipo`, `sin_codigo_reversion`.
  Desconocida: `sin_analizar`, `depende_del_entorno`.
- `estrategia`: `restaurar_estado_previo`, `codigo` (solo `comando`) o `ninguna`.

**Respaldo**: registro de escritura anticipada, `<raiz>\<uuid>\respaldo.json`.
1. Al confirmar el plan (ADR 0011) se crea con `estado: en_curso`.
2. Por cada átomo: capturar → agregar la entrada `pendiente` con `estado_previo` → escribir el archivo
   (temporal + reemplazo) y **releerlo** → aplicar → releer el sistema → actualizar `resultado`.
3. Al terminar, `completo`; si se canceló o hubo un corte, `incompleto`. Un `completo` no tiene
   entradas pendientes.

**Si no se pudo capturar, no se aplica** (R-RSP-CAPTURA):

| `resultado` | Qué pasó | `estado_previo` | `error` | Se revierte |
|---|---|---|---|---|
| `pendiente` | capturado; la escritura no está confirmada | sí | no | sí |
| `aplicado` | escrito y confirmado por relectura | sí | no | sí |
| `ya_estaba_aplicado` | no se tocó nada | sí | no | no |
| `fallido` | se intentó escribir y no quedó | sí | sí | sí, pudo quedar a medias |
| `omitido` | no se intentó escribir | no | sí | no |

**Autocontenido**: la entrada copia `tipo`, `accion`, `valor`, `tipo_dato`, `requiere`, `estrategia` y,
en opacos, `codigo_reversion`; y guarda `objetivo_resuelto`. Para restaurar no hace falta el catálogo.

**Registro, qué se captura** (R-RSP-REG-PREVIO):

| Acción | `clave_existia` | `ancestro_existente` | `valor_existia` (+ `tipo_dato`, `valor`) | `arbol` |
|---|---|---|---|---|
| establecer_valor, eliminar_valor | sí | si la clave no existía | sí | no |
| crear_clave | sí | si la clave no existía | no | no |
| eliminar_clave | sí | si la clave no existía | no | si la clave existía |

`ancestro_existente` es la ruta más profunda de `ruta` que ya existía (`""` = la raíz de la colmena).

**Registro, qué se revierte**:
1. Se repone el valor o el árbol; si el valor no existía, se borra.
2. Si la clave no existía, se borran de abajo hacia arriba las claves entre `ruta` y
   `ancestro_existente`, **solo las que estén vacías**.
3. Las que no se pudieron borrar porque tienen algo quedan en `claves_restantes`. Después de cada
   reversión posterior, en cualquier respaldo, se vuelven a intentar, y se sacan de la lista al borrarlas.

**Intentos**: `reversiones[]` guarda cada intento con resultado, momento, motor, cuenta, `error` si no
salió y `claves_restantes`. Manda el último; después de un `revertido` no hay más.

**No se captura, y por lo tanto no se aplica** (`omitido`, `CAPTURA_IMPOSIBLE`), un `eliminar_clave`
cuyo árbol tenga más de 25 niveles de subclaves (contando la clave borrada como nivel 0), un enlace
simbólico de registro, un tipo REG fuera de la lista del contrato, una subclave ilegible o permisos
propios no heredados, porque el formato no guarda permisos.

**Una sola raíz, en la que solo escriben los administradores** (H-13):
`%ProgramData%\OptimizerRebuild\respaldos\`.
- La carpeta se obtiene con la API de carpetas conocidas (`FOLDERID_ProgramData`), no de la variable de
  entorno, que el usuario puede cambiar.
- Se crea con `O:BAG:SYD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)`: dueño Administradores, sin heredar, acceso
  solo para SYSTEM y Administradores.
- Cualquier usuario puede crear carpetas en `%ProgramData%`, así que si ya existe se comprueba en
  `OptimizerRebuild` y en `respaldos`: dueño SYSTEM o Administradores, no es un enlace, no hereda
  permisos y nadie más puede escribir. Si algo falla, el motor **no la usa ni la repara**: avisa y no
  aplica.
- Solo se restaura desde esa raíz. No se siguen enlaces al leer, escribir, copiar ni vaciar.
- `copia.ruta_relativa` empieza con `archivos/` y no admite segmentos `.` ni `..`.

**Una sola sesión por equipo**: mutex `Global\OptimizerRebuild-Sesion`, el mismo en los dos motores.
Acceso denegado al abrirlo = ocupado. Un mutex abandonado se toma, y se revisa si quedó un respaldo
`en_curso` (ADR 0011).

**JSON**: no hay nulos, un campo sin dato se omite. UTF-8 sin BOM.

**Opacos** (`tipo = comando`, provisional): los ejecutan los dos motores en un proceso hijo de Windows
PowerShell; la GUI C# llama a PowerShell (P-09). Van marcados como avanzados. No capturan estado: se
revierten con `codigo`, o no se revierten. Cómo responde la consulta se cierra en su rebanada (H-18).

Vectores: `ida-y-vuelta-registro.json`, `reversion-varias.json` y `raiz-respaldos.json`.

## Alternativas
- **H-03, propuesta de R** (`captura: completa | imposible` y `se_intento_escribir`): dos campos que
  siempre se deducen. `omitido` ya significa "no se intentó escribir" y `fallido`, "se intentó". Con
  `estado_previo` obligatorio en uno y prohibido en el otro, el esquema lo comprueba solo.
- **H-13, propuesta de R** (restaurar con límites desde la raíz del usuario): sin modo sin administrador
  no hace falta esa raíz. Una sola es más simple y no mezcla niveles de confianza.
- **H-12, dar lectura al usuario destino**: no hace falta, el programa siempre puede leerla.
- **S-04, `atomo_inverso`**: eliminado. El estado previo ya alcanza y buscar el inverso exigía el
  catálogo.
- Guardar permisos (SDDL) de cada clave del árbol: se reconsidera en T-011 con casos reales; agregarlo
  es un cambio MENOR.
- Punto de restauración del sistema como único respaldo: se puede desactivar y no es por átomo.
- `reg export`: formato de texto con codificación y escapes propios. Descartado.

## Consecuencias
- Un respaldo copiado a otra carpeta no se restaura desde la interfaz.
- Los tipos provisionales definen `objetivo_resuelto` y cierran `estado_previo` en su rebanada.
- El punto de restauración (RF-11) no tiene lugar en el respaldo todavía: cómo se registra y qué se hace
  si está desactivado se define en T-011, como campo opcional.
