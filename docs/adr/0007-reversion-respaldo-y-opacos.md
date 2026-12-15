# 0007. Reversión, formato de respaldo compartido y átomos opacos

Estado: aceptado (A1), reescrito en T-004 (H-01, H-03, H-04, H-12, H-13, H-15, H-25, H-28, S-04, P-15 a P-18,
D-09, D-10). Aclarado en T-007 (ADR 0014) y con los ensayos de T-009a (ADR 0015).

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

**Primero se respalda todo, después se cambia** (P-17). `<raiz>\<uuid>\respaldo.json` se escribe completo
antes de tocar el sistema, y después solo se le agregan resultados.

*Fase 1, preparar. No cambia nada del equipo:*
1. Al confirmar el plan (ADR 0011) se captura el estado previo de **todos** sus átomos, en el orden del
   plan. Cada uno queda `pendiente`, `ya_estaba_aplicado` u `omitido` (no se pudo capturar, o depende de
   uno así). Un `omitido` no frena al resto. Primero se mira la dependencia: si depende de uno `omitido`
   queda `DEPENDENCIA_FALLIDA`, aunque tampoco se haya podido capturar o ya estuviera aplicado.
2. Se calcula el espacio y se comprueba que alcanza (abajo).
3. Se crea la **reserva** y se escribe el respaldo con `estado: en_curso`. Los dos se vuelcan al disco
   (`FlushFileBuffers`), y el respaldo se relee y se compara. Se escribe como `respaldo.json.tmp` y recibe su
   nombre final recién después de compararlo, así que **si existe `respaldo.json`, la fase 1 terminó**. Las
   actualizaciones usan ese mismo nombre temporal. El cambio de nombre, la primera vez y siempre, se hace con
   `MoveFileExW` y `MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH`, que no vuelve hasta que está en el disco.
   `File.Replace`, `File.Move` y `Move-Item` no lo aseguran: un corte podría perder el nombre con cambios ya hechos.
4. Si falla el 2 o el 3, por la causa que sea (disco lleno, sin permiso, raíz no segura, lo releído no
   coincide), **no se aplica nada**: se borra lo que se haya escrito, se avisa la causa con
   `RESPALDO_NO_DISPONIBLE` y no se deja aplicar hasta resolverla.
5. **Cancelar antes de empezar el primer cambio** borra lo que se haya escrito y no deja respaldo: no se
   tocó nada.

Un plan vacío no se confirma y no deja respaldo. Uno en el que todo `ya_estaba_aplicado` u `omitido` sí lo
deja, `completo`: es el registro de lo que se pidió.

*Fase 2, cambiar.* Por cada entrada `pendiente`, en orden:
1. Se relee el objetivo y se compara con lo capturado: mismo valor (tipo y bytes) y las mismas claves
   existentes, **sin contar las que creó esta misma sesión**, también las de un átomo que terminó `fallido`
   (si no se puede releer, todas las que le faltaban). Si algo cambió por fuera, no se escribe:
   `omitido` con `MODIFICADO_ANTES`. No se vuelve a capturar, porque el respaldo ya está cerrado; para
   aplicarlo, la persona confirma un plan nuevo. Si ahora no se puede leer, `CAPTURA_IMPOSIBLE`.
2. Se escribe, se relee el sistema y se actualiza `resultado` (archivo temporal, volcado y reemplazo).
3. Que Windows rechace un cambio no frena nada: queda `fallido` y el resto continúa.

Antes del paso 1 se mira la dependencia: si falló o se omitió, `omitido` con `DEPENDENCIA_FALLIDA`, aunque
además algo haya cambiado por fuera. Esta fase solo cambia entradas `pendiente`: un `ya_estaba_aplicado` sigue
así aunque después falle algo de lo que depende, y cumple la dependencia de los que siguen.

Entre la relectura y la escritura queda un instante sin cubrir: el registro no permite "escribir solo si
no cambió". Se acepta.

Al terminar se borra la reserva y el estado pasa a `completo`; si se canceló, se frenó o hubo un corte, a
`incompleto`, **también si fue en el último átomo** y ya no faltaba nada. Un `completo` no tiene entradas
pendientes.

**Espacio necesario.** `maximo` = bytes del respaldo listo para guardar + por cada entrada que va a
recibir un resultado o un intento, 8192 + 6 × (suma de los largos, en caracteres, de las rutas que puede
llevar en `claves_restantes`; 0 al aplicar). Una operación necesita **3 × `maximo` + 16 MiB** libres en el volumen
de la raíz: el archivo, su reemplazo temporal, la reserva y un margen.

**Para aplicar se pide más: lo de aplicar y lo de revertir todo después** (D-15), con el respaldo ya escrito. Si no,
con el espacio justo se aplicaría algo que no se puede sacar.

- `escrito` = bytes del respaldo listo para guardar + 8192 por cada entrada `pendiente`: lo más que puede ocupar
  al terminar.
- `maximo` de revertir = `escrito` + bytes de los otros respaldos que hoy tienen `claves_restantes` + por cada
  entrada `pendiente`, 8192 + 6 × (suma de los largos de las rutas que puede crear).
- **Para aplicar: `escrito` + 16 MiB + 3 × `maximo` de revertir + 16 MiB.** Alcanza siempre para aplicar. El primer
  margen es para lo que Windows ocupa de más al guardar; el segundo queda entero para la reversión.

Para revertir se sigue pidiendo 3 × `maximo` + 16 MiB, sin descontar nada (D-10). Si después otro programa llena el
disco, la reversión no empieza hasta liberar lugar. Para acotar la cuenta, `mensaje` tiene un máximo de 1000
caracteres. Vectores: `espacio.json`.

**La reserva** es `<raiz>\<uuid>\reserva.bin`, de `maximo` bytes. Se llena con bytes que no se comprimen,
porque un archivo disperso o comprimido no aparta espacio. Si otro programa llena el disco y no se puede
anotar un resultado, se borra la reserva y con ese lugar se guarda por última vez.

**Si igual falla algo después de empezar**, el estado previo de todo el plan ya está en el disco:

| Qué pasa | Qué hace el motor | Qué queda | Qué ve la persona |
|---|---|---|---|
| el disco se llena | anota el último resultado usando la reserva y **se frena**; los que faltaban quedan `omitido` con `RESPALDO_NO_DISPONIBLE` | respaldo `incompleto`, al día | qué se aplicó, qué no y por qué. Puede revertir |
| ni con la reserva se puede guardar | **se frena** | respaldo `en_curso`, con todos los estados previos | la causa; al volver a abrir, la fila siguiente |
| corte de luz o cierre forzado | nada | respaldo `en_curso`, como se guardó la última vez | al abrir: la sesión anterior no terminó, qué cambios están y cuáles no, y la opción de revertir. No se escribe nada en el sistema (ADR 0011) |

El reemplazo deja siempre un archivo entero, el viejo o el nuevo. El atraso es de un solo átomo: su
entrada sigue `pendiente` con su estado previo, y se puede revertir. Queda afuera que se rompa el disco.

**Límite aceptado.** Si otro programa cambia el objetivo entre las dos fases **y además** hay un corte justo en
ese átomo, el `MODIFICADO_ANTES` no llega a anotarse. Al revertir no se puede distinguir lo ajeno de lo propio en
dos casos: una clave vacía que creó el otro se borra, y un valor que el otro dejó igual al del átomo vuelve al
previo. Cualquier otro valor ajeno se detecta y pide confirmación (ADR 0011).

**Revertir sigue la misma regla** (D-10). Antes de empezar se leen enteros y se validan los respaldos que
se van a revertir, se comprueba el espacio de todos los que se van a actualizar, también los que tienen
`claves_restantes`, y se crea la reserva. Si algo falla, **la reversión no empieza**. Si después no se
puede anotar un intento, se usa la reserva y se frena; sin reserva, la entrada queda sin el intento, y
revertirla otra vez da `revertido` sin escribir.
- La reserva es **una sola por reversión**, aunque abarque varios respaldos: va en la carpeta del primero que se
  revierte y mide la suma de sus `maximo`. El espacio necesario se calcula con esa suma.
- Cancelar una reversión termina la entrada en curso y anota su intento. Las demás quedan sin intento y se
  pueden revertir después. El `estado` del respaldo no cambia.
- Un corte no cambia el `estado` del respaldo: se vuelve a revertir. La reserva que quede se borra al abrir.

**Qué se hace al abrir** con cada carpeta de la raíz, una vez tomado el mutex. **Qué archivos hay se decide
listando la carpeta**: `File.Exists` y `Test-Path` también dicen que no cuando falta permiso. Si no se puede listar, se
saltea con aviso y no se borra nada. Un archivo de la lista está:
- **entero**: se leyó, es un JSON completo, cumple el esquema y es de la misma MAYOR;
- **cortado**: se leyó hasta el final y no es un JSON completo (también vacío o lleno de ceros);
- **ilegible**: no se pudo leer (permisos, antivirus, error de disco), o es un JSON completo que no
  cumple el esquema o es de otra MAYOR. Ante la duda, es ilegible. Un `respaldo.json` cortado se trata como ilegible.

| `respaldo.json` | Qué significa | Qué se hace |
|---|---|---|
| entero, `en_curso` | hubo un corte al aplicar | se borra el temporal, se cierra la sesión (ADR 0011) y después se borra la reserva |
| entero, otro estado | terminó; pudo cortarse una reversión | se borran el temporal y la reserva; se usa |
| ilegible | está bloqueado o sin permiso, se dañó o es de una versión más nueva | **se saltea con aviso** (`ui.respaldo.ilegible`): no se borra ni se repara nada |
| falta, y el temporal está entero | corte al final de la fase 1, o un corte de luz que perdió el cambio de nombre | el temporal pasa a ser `respaldo.json` y se sigue **según su `estado`**: `en_curso`, primera fila; otro, segunda |
| falta, y el temporal no está o está cortado | corte en la fase 1: no se tocó nada | se borra la carpeta, sin avisar; si tiene un archivo que no es del programa, se saltea con aviso (`ui.respaldo.ajeno`) |
| falta, y el temporal está ilegible | no se sabe qué tiene | **se saltea con aviso**: no se borra nada |

**Un respaldo ilegible no bloquea nada**, salvo que sea uno de los que se van a revertir. No cuenta para RF-10 ni
se reintentan sus `claves_restantes`, y el aviso dice cuál es. Se puede porque aplicar captura todo de nuevo y
revertir compara con el estado actual antes de escribir. Vectores: `carpetas.json`.

**Átomos que comparten claves nuevas.** Los dos se capturan antes de que exista la clave, así que los dos
tienen `clave_existia: false` y el mismo `ancestro_existente`. En orden inverso, el segundo saca su valor y
deja la clave, que todavía tiene el del primero, en `claves_restantes`; el primero saca el suyo y la borra.
Revertir solo uno no toca lo del otro. Si la colmena del usuario no está cargada, las `claves_restantes` no se tocan: no
se sabe si siguen, y se reintentan cuando esté cargada. Vectores: `sesion.json`, `reversion-varias.json`.

**Si no se pudo capturar, no se aplica** (R-RSP-CAPTURA):

| `resultado` | Qué pasó | `estado_previo` | `error` | Se revierte |
|---|---|---|---|---|
| `pendiente` | capturado; la escritura no empezó o no está confirmada | sí | no | sí |
| `aplicado` | escrito y confirmado por relectura | sí | no | sí |
| `ya_estaba_aplicado` | no se tocó nada | sí | no | no |
| `fallido` | se intentó escribir y no quedó | sí | sí | sí, pudo quedar a medias |
| `omitido` | no se intentó escribir | no | sí | no |

**Autocontenido**: la entrada copia `tipo`, `accion`, `valor`, `tipo_dato`, `requiere`, `estrategia` y,
en opacos, `codigo_reversion`; y guarda `objetivo_resuelto`. Para restaurar no hace falta el catálogo.
`estrategia` puede ser `ninguna` aunque el átomo diga otra cosa. Queda para el caso de que el ensayo
muestre que Windows no deja recrear cierto enlace (P-16); hoy ninguna acción lo usa.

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
   `ancestro_existente`, **solo las que estén vacías** y sin seguir enlaces (cómo: ADR 0004). Un enlace abierto así
   tiene un valor, así que no está vacío y no se borra.
3. Las que no se pudieron borrar porque tienen algo quedan en `claves_restantes`. Después de cada
   reversión posterior, en cualquier respaldo, se vuelven a intentar, y se sacan de la lista al borrarlas.

**Intentos**: `reversiones[]` guarda cada intento con resultado, momento, motor, cuenta, `error` si no
salió y `claves_restantes`. Manda el último; después de un `revertido` no hay más.

**No se captura, y por lo tanto no se aplica** (`omitido`, `CAPTURA_IMPOSIBLE`), solo lo que no se puede
leer.

**`eliminar_clave` es provisional** (D-09): P-15 pide una copia fiel de la clave, con sus permisos.
**Los enlaces se respaldan como enlaces y se recrean** (P-16): una clave que es un enlace se guarda en
`arbol` como `enlace {destino, crudo, permisos}`, sin valores ni subclaves. Nunca se sigue: se abre con
`REG_OPTION_OPEN_LINK`, se borra el enlace y no el destino, y al revertir se crea otra vez con esos bytes y
permisos. En los ensayos Windows dejó recrear las 25 combinaciones de enlaces, así que ninguna queda
irreversible (T-009a). Mientras tanto `arbol` es una forma de trabajo: fuera de los enlaces, no guarda permisos ni tipos raros y llega a 25 niveles; lo que no
entra da `CAPTURA_IMPOSIBLE`. Se espera reemplazarlo por una copia en un archivo (`RegSaveKeyExW`). Ningún
motor publicado la recibe (ADR 0008). Lo que la rebanada tiene que cumplir, medido en T-009a:
- **La ruta y el hash SHA-256 de la copia son obligatorios. El hash se comprueba antes de borrar la clave y otra vez
  antes de reponerla**; si no coincide, no se toca nada. `RegRestoreKeyW` con una copia cortada o dañada devuelve 0
  y reemplaza la clave por lo que pudo leer.
- El hash sirve solo para saber si la copia se dañó: dos copias de la misma clave no son iguales byte a byte.
- Al reponer, primero se borra la clave y después se restaura: encima de una abierta por otro programa da error.
- Al reponer permisos se conserva la marca de heredados (`AUTO_INHERIT_REQ`), y no se toca la auditoría si no había.
- Queda por decidir qué hacer con lo volátil: las subclaves volátiles no entran en la copia y no vuelven, y un
  enlace volátil no se distingue de uno permanente.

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
- **No se borra ni se toma posesión de nada ajeno** (D-16), aunque una cuenta común pueda así impedir que el
  programa aplique. El aviso (`ui.bloqueo.carpeta`) dice qué ruta lo impide y cómo resolverlo.
- Solo se restaura desde esa raíz. No se siguen enlaces al leer, escribir, copiar ni vaciar.
- `copia.ruta_relativa` empieza con `archivos/` y no admite segmentos `.` ni `..`.

**Una sola sesión por equipo**: mutex `Global\OptimizerRebuild-Sesion`, el mismo en los dos motores.
Acceso denegado al abrirlo = ocupado, con otro texto (`ui.bloqueo.mutex`), porque lo puede haber creado otro
programa; si lo tiene otra ventana del programa, `ui.bloqueo.otra_sesion`. Un mutex abandonado se toma.
**Al abrir se busca siempre un respaldo `en_curso`**, haya o no aviso de abandono: si el proceso murió y nadie más
tenía abierto el mutex, Windows lo crea de nuevo sin decir nada.

**JSON**: no hay nulos, un campo sin dato se omite. UTF-8 sin BOM.

**Opacos** (`tipo = comando`, provisional): los ejecutan los dos motores en un proceso hijo de Windows
PowerShell; la GUI C# llama a PowerShell (P-09). Uno que sabe consultar el valor inicial, guardarlo y
reponerlo es una opción reversible común; si no, es irreversible y se oculta como cualquier otra (P-18,
P-10). Hoy `previo_comando` está vacío y solo se revierten con `codigo` (R-REV-COMANDO): dónde se guarda el
valor consultado y cómo responde la consulta se cierran en su rebanada (H-18).

Vectores: `ida-y-vuelta-registro.json`, `reversion-varias.json`, `reversion-entrada.json`,
`raiz-respaldos.json`, `sesion.json`, `espacio.json` y `carpetas.json`.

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
- Capturar cada átomo justo antes de escribirlo (versión anterior): el respaldo puede faltar a mitad del
  plan, con cambios ya hechos. Reemplazado por P-17. Lo que se pierde, una captura inmediata, lo cubre
  releer y comparar antes de escribir.
- Comprobar el espacio sin reservarlo: otro programa puede ocuparlo después.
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
