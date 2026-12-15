# 0007. Reversión, formato de respaldo compartido y átomos opacos

Estado: aceptado (A1), reescrito en T-004 (H-01, H-03, H-04, H-12, H-13, H-15, H-25, H-28, S-04, P-15 a P-18,
D-09, D-10).

## Contexto
Cada cambio se respalda y se puede revertir, y un respaldo hecho con un motor se restaura con el otro.
La revisión encontró que revertir dejaba claves creadas, que el respaldo no podía contar lo que salió
mal, que hacía falta el catálogo para restaurar y que un programa sin permisos podía editarlo.

## Decisión
**Los valores se respaldan en crudo** (P-15): número de tipo y bytes, tal cual estaban. Que un tipo sea raro
ya no impide el cambio.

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
`estrategia` puede ser `ninguna` aunque el átomo diga otra cosa, si en ese equipo no se puede revertir
(P-16); hoy ninguna acción congelada lo usa.

**Si el respaldo no se puede guardar, no se cambia nada** (P-17), tampoco al revertir (D-10). Vale para
cualquier causa: disco lleno, sin permiso, la raíz no es segura, o lo releído no es lo que se escribió.

| Cuándo falla | Qué se hace | Qué queda en el disco |
|---|---|---|
| al empezar a aplicar: no se puede crear y releer | no se aplica nada | nada, o un respaldo sin entradas |
| al guardar la entrada de un átomo, antes de escribir | ese átomo no se aplica y el plan **se frena** | lo anterior, con su respaldo |
| al anotar el resultado, después de escribir | el plan **se frena** | la entrada `pendiente`, que se puede revertir |
| al empezar a revertir: cada respaldo que se va a tocar se vuelve a guardar igual y se relee | no se revierte nada | el respaldo sin cambios |
| al anotar un intento de reversión | **se frena**; no se revierte la siguiente | la entrada sin el intento: revertirla otra vez da `revertido` sin escribir |

- El motor avisa la causa con `RESPALDO_NO_DISPONIBLE`, y no deja aplicar ni revertir hasta que se pueda
  guardar. Los átomos que no se llegaron a procesar no tienen entrada.
- El aviso no se guarda en el respaldo, porque no se puede. El archivo queda `en_curso`, y al abrir otra
  vez se cierra como una sesión interrumpida (ADR 0011): la entrada `pendiente` se resuelve mirando el
  sistema.

**Registro, qué se captura** (R-RSP-REG-PREVIO):

| Acción | `clave_existia` | `ancestro_existente` | `valor_existia` (+ `crudo`) | `arbol` |
|---|---|---|---|---|
| establecer_valor, eliminar_valor | sí | si la clave no existía | sí | no |
| crear_clave | sí | si la clave no existía | no | no |
| eliminar_clave (provisional) | sí | si la clave no existía | no | si la clave existía |

`ancestro_existente` es la ruta más profunda de `ruta` que ya existía (`""` = la raíz de la colmena).

`crudo` = `{tipo, datos}`: número de tipo (0 a 4294967295) y bytes en hexadecimal en minúscula, `""` si
tiene 0 bytes. Está si y solo si el valor existía. `tipo_dato` y `valor` son una **ayuda para leerlo**: se
escriben juntos, y si y solo si tiene forma legible exacta (ADR 0004, R-RSP-CRUDO).

**Registro, qué se revierte**:
1. Se repone el valor escribiendo `crudo` tal cual, **nunca** desde `tipo_dato` y `valor`; si no existía,
   se borra. Así hay un solo camino de escritura, igual en los dos motores.
2. Si la clave no existía, se borran de abajo hacia arriba las claves entre `ruta` y
   `ancestro_existente`, **solo las que estén vacías**.
3. Las que no se pudieron borrar porque tienen algo quedan en `claves_restantes`. Después de cada
   reversión posterior, en cualquier respaldo, se vuelven a intentar, y se sacan de la lista al borrarlas.

**Intentos**: `reversiones[]` guarda cada intento con resultado, momento, motor, cuenta, `error` si no
salió y `claves_restantes`. Manda el último; después de un `revertido` no hay más.

**No se captura, y por lo tanto no se aplica** (`omitido`, `CAPTURA_IMPOSIBLE`), solo lo que no se puede
leer.

**`eliminar_clave` es provisional** (D-09): P-15 pide una copia fiel de la clave, con sus permisos, y P-16,
no seguir enlaces. Cómo se hace hay que probarlo escribiendo, en la máquina virtual (T-009a). Hasta
entonces `arbol` es una forma de trabajo: no guarda permisos ni tipos raros y llega a 25 niveles; lo que no
entra da `CAPTURA_IMPOSIBLE`. Se espera reemplazarlo por una copia en un archivo, con ruta y hash. Ningún
motor publicado la recibe (ADR 0008).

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
PowerShell; la GUI C# llama a PowerShell (P-09). Uno que sabe consultar el valor inicial, guardarlo y
reponerlo es una opción reversible común; si no, es irreversible y se oculta como cualquier otra (P-18,
P-10). Hoy `previo_comando` está vacío y solo se revierten con `codigo` (R-REV-COMANDO): dónde se guarda el
valor consultado y cómo responde la consulta se cierran en su rebanada (H-18).

Vectores: `ida-y-vuelta-registro.json`, `reversion-varias.json`, `reversion-entrada.json`,
`raiz-respaldos.json` y, para P-17, también `plan.json`.

## Alternativas
- **H-03, propuesta de R** (`captura: completa | imposible` y `se_intento_escribir`): dos campos que
  siempre se deducen. `omitido` ya significa "no se intentó escribir" y `fallido`, "se intentó". Con
  `estado_previo` obligatorio en uno y prohibido en el otro, el esquema lo comprueba solo.
- **H-13, propuesta de R** (restaurar con límites desde la raíz del usuario): sin modo sin administrador
  no hace falta esa raíz. Una sola es más simple y no mezcla niveles de confianza.
- **H-12, dar lectura al usuario destino**: no hace falta, el programa siempre puede leerla.
- **S-04, `atomo_inverso`**: eliminado. El estado previo ya alcanza y buscar el inverso exigía el
  catálogo.
- Guardar solo `tipo_dato` y `valor` (versión anterior): no repone idéntico un valor mal formado ni de
  tipo raro, y esos valores existen en equipos reales. Descartado (P-15).
- Seguir aplicando sin respaldo, o dejar revertir aunque no se pueda anotar: lo prohíben P-17 y D-10.
- Cortar y deshacer lo ya aplicado cuando el respaldo falla: lo aplicado tiene su respaldo, y deshacerlo
  también exige escribir. Descartado.
- Punto de restauración del sistema como único respaldo: se puede desactivar y no es por átomo.
- `reg export`: formato de texto con codificación y escapes propios. Descartado.

## Consecuencias
- Un respaldo copiado a otra carpeta no se restaura desde la interfaz.
- Los tipos provisionales definen `objetivo_resuelto` y cierran `estado_previo` en su rebanada.
- El punto de restauración (RF-11) no tiene lugar en el respaldo todavía: cómo se registra y qué se hace
  si está desactivado se define en T-011, como campo opcional.
