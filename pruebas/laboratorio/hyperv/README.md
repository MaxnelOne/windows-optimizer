# Laboratorio en Hyper-V

Windows Sandbox (`../laboratorio.ps1`) no sirve para todo: es Enterprise, no trae las apps preinstaladas, no
deja usar DISM ni capacidades, no reinicia y quita `SeDebugPrivilege`. Para eso están estas VM de Hyper-V con
**Windows 11 Pro** 26300 sin activar, creadas desde cero por nosotros y siempre devueltas a un punto limpio.

Requisitos: Hyper-V activo y la cuenta en «Administradores de Hyper-V». Nada pide elevar.

## Crear las VM (una vez)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\crear-vm.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\clonar-vm.ps1
```

`crear-vm.ps1` arma `OptLab-W11`:

| Paso | Qué hace |
|---|---|
| ISO | lee la lista de imágenes del `install.wim` sin DISM y elige la edición `Professional` |
| Respuesta | escribe un `autounattend.xml` propio (`respuesta.ps1`) y lo mete en una ISO chica armada con IMAPI2FS, que trae Windows |
| VM | generación 2, arranque seguro, vTPM, 4 procesadores, VHDX dinámico de 64 GB en `D:\VMs\OptLab-W11\`. 4 GB fijos para instalar (Windows los exige) y después memoria dinámica: inicio 3 GB, mínimo 2, máximo 4 |
| Instalación | sin red (el adaptador no está conectado), es-MX, cuenta local `optlab` con clave al azar, sin cuenta Microsoft. Unos 20 min |
| Punto limpio | arranca desde el disco, espera 5 min de calma y toma el punto `limpio` **con la VM prendida** |

La cuenta y la clave quedan en `D:\VMs\OptLab-W11\laboratorio.json`, fuera del repo. Si se corta durante la
instalación, `-Continuar` retoma sin reinstalar. `-Reemplazar` borra la VM anterior y sus copias (solo las del
laboratorio) y la crea de nuevo.

`clonar-vm.ps1` arma `OptLab-W11-2` sobre un disco diferencial cuyo padre es el disco base de la primera, que
desde el punto limpio ya no cambia y queda de solo lectura. **No borres el punto `limpio` de `OptLab-W11`**:
Hyper-V combinaría el disco y rompería la copia. Toma su propio punto limpio y queda anotada en
`laboratorio.json`. Se niega si en el disco quedarían menos de 8 GB libres.

`pantalla.ps1 -Destino x.png` guarda una captura de la pantalla de una VM, para ver en qué anda.

## Correr una prueba

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\correr.ps1 -Script pruebas\laboratorio\hyperv\pruebas\humo.ps1
```

Toma una VM libre, la vuelve al punto limpio, copia la entrada por PowerShell Direct, corre el script, trae
`C:\OptLab\salida` a `resultados\<fecha>-hyperv-<script>-xxxx\salida\` y deja la VM apagada.

| Parámetro | Qué hace |
|---|---|
| `-Script`, `-Incluir`, `-Argumentos`, `-PowerShell7` | igual que en `laboratorio.ps1` |
| `-Cuenta` | `administrador` (por defecto): la cuenta local `optlab`, elevada y con su `HKU\<SID>` cargado. `sistema`: LocalSystem. `interactivo`: `optlab` iniciada en el escritorio (ver abajo) |
| `-TiempoLimite` | segundos desde que la VM responde: copia, fases, reinicios y resultados. 900 por defecto |
| `-ConRed` | conecta el adaptador a `-Conmutador` (`Default Switch`). Sin esto, el adaptador está desconectado |
| `-Reinicios N` | cuántas veces se puede reiniciar la VM a mitad de la prueba. 0 por defecto |
| `-Esperar N` | segundos que espera a que se libere una VM y haya memoria para prenderla. 0 por defecto: si no hay, sale con 3 |
| `-Maquina` | una VM en particular, en lugar de la primera libre |

El script ve las mismas variables que en Sandbox: `OPTLAB_REPO` (el repo copiado, de solo lectura, en
`C:\OptLab\entrada\repo`), `OPTLAB_SALIDA`, `OPTLAB_ENTRADA` y además `OPTLAB_FASE`. Lo que imprime queda en
`consola.txt`.

Escribe un JSON por pantalla y en `laboratorio.json` de la carpeta de resultados:

| Código | `estado` | Qué pasó |
|---|---|---|
| 0 | `ok` | el script terminó con 0 |
| 1 | `script_fallo` | el script terminó con otro código (`codigo_script`) |
| 2 | `cortado` | se agotó el tiempo, o la salida pasó los 512 MB |
| 3 | `ocupado` | no hay VM libre, o no hay memoria para prenderla |
| 4 | `error_laboratorio` | falta un archivo, no respondió la VM u otro problema del laboratorio |
| 5 | `vm_prendida` | no se pudo apagar la VM |

Suma `vm`, `fases`, `reinicios`, `segundos_restaurar` y `segundos_script`.

### Dos pruebas a la vez

Cada VM tiene su bloqueo, y una corrida toma la primera libre. Las dos tienen memoria dinámica (2 a 4 GB):
el punto limpio se tomó con unos 2 GB asignados, así que prender una pide unos 2,5 GB y no 4. Antes de
prender, `correr.ps1` mira la memoria libre con un bloqueo común, para que dos corridas no vean la misma. Si
igual falta (Hyper-V falla con 0x800705AA), apaga la VM a medio prender y, con `-Esperar`, reintenta cada
30 s; sin `-Esperar`, sale con 3.

`memoria-dinamica.ps1 -Maquina <vm>` pasó a memoria dinámica las VM que se habían creado con 4 GB fijos: vuelve
al disco del punto limpio sin su memoria guardada, arranca Windows con memoria dinámica y toma un punto
`limpio` nuevo. El viejo queda como `estatica`, padre del nuevo. **No lo borres**: en `OptLab-W11` combinaría
el disco base del que dependen las copias.

### Reiniciar a mitad de la prueba

`OPTLAB_FASE` vale 1 en la primera corrida. Si el script termina con **3010** (el código de Windows para «hace
falta reiniciar») y quedan reinicios, la VM se reinicia de forma ordenada y el script corre de nuevo con
`OPTLAB_FASE=2`, y así. Si el script reinicia la VM por su cuenta, también se sigue con la fase siguiente.
Lo escrito en el disco sobrevive; la consola de cada fase queda en `consola.txt`, `consola-fase2.txt`, etc.
Ejemplo: `pruebas\reinicio.ps1`, con `-Reinicios 1`.

### Por qué PowerShell Direct y no `vm\arranque.ps1`

En Sandbox, `arranque.ps1` corre como SYSTEM y lanza la prueba con una tarea programada de una cuenta nueva.
En esta VM, **toda tarea programada de una cuenta de usuario queda en cola para siempre** (con clave o S4U,
también con `optlab`). Las de SYSTEM sí corren. Por eso:

- `administrador`: `correr.ps1` abre una sesión de PowerShell Direct (`New-PSSession -VMName`) con la cuenta
  `optlab`, que ya viene elevada (nivel alto) y con su perfil cargado, y corre ahí el `.cmd` de la fase.
- `sistema`: una tarea programada de LocalSystem corre el mismo `.cmd`.
- `interactivo`: para lo que necesita a alguien en el escritorio, como la Tienda (`winget` con `msstore`
  falla por PowerShell Direct con 0x80070520). Antes de la fase 1 se activa el inicio automático de `optlab`
  (su clave de prueba queda en `Winlogon\DefaultPassword` de la VM) y se reinicia. Cada fase espera a que esté
  su `explorer` y corre el `.cmd` con una tarea programada de tipo `Interactive`, elevada, en esa sesión: esas
  tareas no quedan en cola. Suma un reinicio, unos 2 min; no cuenta en `-Reinicios`.

Una segunda sesión vigila: el fin de la fase, el tamaño de la salida y la hora de arranque, que es como se
nota un reinicio. Las tareas de usuario no se investigaron más: el arreglo sería instalar otra cosa en la VM.

## El control

`vm\control.psm1` acepta dos laboratorios. En estas VM, en lugar de las tres señales propias de Sandbox, pide
la marca que deja nuestra instalación (`HKLM\SOFTWARE\OptLabHyperV\Id`) y que Hyper-V diga que la VM se llama
`OptLab-…` (`HKLM\SOFTWARE\Microsoft\Virtual Machine\Guest\Parameters`). Firmware de VM, sesión vigente del
lanzador y huella distinta de la PC se piden en los dos. `pruebas\tabla-control.ps1` cubre los dos casos.

## Pruebas y mediciones

| Prueba | Qué mira | Resultado (22/12/2026) |
|---|---|---|
| `pruebas\vacia.ps1` | nada: mide lo que tarda el laboratorio | ok: 38 a 66 s en total, 9 a 22 s de restaurar |
| `pruebas\humo.ps1` | build, edición, apps aprovisionadas, características, hibernación, TPM, arranque seguro, entrada de solo lectura | ok en las dos VM, mismo `resultado_sha256` |
| `pruebas\interactiva.ps1` | con `-Cuenta interactivo`: corre elevada en la sesión del escritorio, junto a su `explorer` | ok: 3,5 min |
| `pruebas\reinicio.ps1` | reinicio pedido con 3010, o hecho por el script (`-Argumentos -Solo`) | ok los dos: unos 2 min por reinicio |

El humo encontró: Professional 26300.9457, es-MX, 48 apps aprovisionadas, 137 características opcionales
(14 activas), 424 capacidades, TPM y arranque seguro activos, sin activar, `SeDebugPrivilege` presente, ningún
adaptador conectado. **La hibernación no está**: el firmware de Hyper-V no ofrece S4 (`powercfg /a`: «El
firmware del sistema no permite la hibernación»), así que las pruebas de hibernación no se pueden hacer acá.

## Prueba de la 0.5 (`prueba-0.5\prueba-0.5.ps1`)

Los ajustes de ida y vuelta, revertir, respaldos de versiones viejas, lo irreversible y lo que sigue tras reiniciar. El
programa y los paquetes publicados van en `resultados\` (git los ignora) y se pasan con `-Incluir`.

| `-Modo` | Qué corre | `-Reinicios` |
|---|---|---|
| `preparacion` | carga el programa, lee Windows y comprueba las huellas | 0 |
| `ensayo` | 7 ajustes de tipos distintos y los respaldos viejos | 0 |
| `ensayo-reinicio` | lo mismo, la impresora XPS y una muestra que se mira tras reiniciar | 4 |
| `todo` | los 234 ajustes | 4 |

- **Va con `-Cuenta interactivo`.** Con `administrador`, `optlab` nunca inició sesión y le faltan los valores de cuenta que
  Windows escribe en el primer inicio (la búsqueda de la barra, el modo claro): no es «Windows limpio» para ellos.
- El inicio automático del laboratorio escribe `EnableFirstLogonAnimation` 0: `bloqueo.sin-animacion-inicial` empieza
  desactivada por eso.
- Volver a «como viene Windows» quita el valor y no la clave que lo contenía (ADR 0024): las claves vacías que quedan se
  cuentan, no son falla. Revertir sí tiene que quitarlas, y eso se compara entero.
- PowerShell 2 no existe en esta versión de Windows: sale como no disponible.

### La prueba completa, por etapas

`prueba-0.5\completa.ps1` corre los 234 en 5 etapas, cada una desde el punto limpio. Si la PC se corta, el mismo comando
saltea las terminadas y repite solo la que quedó a medias. Corta en la primera etapa con fallas; `-Seguir` hace las demás.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\prueba-0.5\completa.ps1 -Programa prog-<commit> -Destino D:\Users\noteb\Optimizer-Rebuild\pruebas\laboratorio\resultados\d2-hyperv
```

| Etapa | Qué corre | Tiempo esperado |
|---|---|---|
| `respaldos` | respaldos de la 0.1 a la 0.4 y lo irreversible | 15 min |
| `ajustes-1` a `ajustes-3` | los ajustes sin reinicio, en tres partes | 20 min cada una |
| `reinicio` | las 5 características y la muestra, con 4 reinicios | 35 min |

Total: cerca de 1 h 50. Es una estimación a partir del ensayo del 24/12/2026 (arranque de 4 a 6 min, preparación de 5,5 y cada
reinicio con su paso, de 4 a 5); el tiempo de 76 ajustes juntos no se midió.

### El paquete que se va a publicar

`prueba-0.5\con-permiso.ps1` corre `paquete.ps1` en la VM: comprueba la huella del .zip, lo abre con `Optimizador.cmd` desde
una sesión sin elevar, aplica, vuelve y revierte tres ajustes por teclado, y prueba `get.ps1 -Desde` con el .zip y con uno
alterado. El pedido de permiso de Windows lo contesta desde la PC, con el teclado de la VM, y deja una captura de cada uno.
