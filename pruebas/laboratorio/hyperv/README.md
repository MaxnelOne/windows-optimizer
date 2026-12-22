# Laboratorio en Hyper-V

Windows Sandbox (`../laboratorio.ps1`) no sirve para todo: es Enterprise, no trae las apps preinstaladas, no
deja usar DISM ni capacidades, no hiberna, no reinicia y quita `SeDebugPrivilege`. Para eso está esta VM de
Hyper-V con **Windows 11 Pro** sin activar, creada desde cero por nosotros y siempre devuelta a un punto limpio.

Requisitos: Hyper-V activo y la cuenta en «Administradores de Hyper-V». No hace falta elevar.

## Crear la VM (una vez)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\crear-vm.ps1
```

| Paso | Qué hace |
|---|---|
| ISO | lee la lista de imágenes del `install.wim` sin DISM y elige la edición `Professional` |
| Respuesta | escribe un `autounattend.xml` propio (`respuesta.ps1`) y lo mete en una ISO chica armada con IMAPI2FS, que trae Windows |
| VM | generación 2, arranque seguro, vTPM, 4 GB fijos, 4 procesadores, VHDX dinámico de 64 GB en `D:\VMs\OptLab-W11\` |
| Instalación | sin red (el adaptador no está conectado), es-MX, cuenta local `optlab` con clave al azar, sin cuenta Microsoft |
| Punto limpio | reinicia desde el disco, espera 5 min de calma y toma el punto `limpio` **con la VM prendida** |

La cuenta y la clave quedan en `D:\VMs\OptLab-W11\laboratorio.json`, fuera del repo. `-Reemplazar` borra la
VM anterior (solo si es la del laboratorio) y la crea de nuevo. `pantalla.ps1 -Destino x.png` guarda una
captura de la pantalla de la VM, para ver en qué anda.

## Correr una prueba

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\correr.ps1 -Script pruebas\laboratorio\hyperv\pruebas\humo.ps1
```

Vuelve al punto limpio, copia por PowerShell Direct, corre el script con `vm\arranque.ps1` (mismas cuentas
y variables que en Sandbox), trae `C:\OptLab\salida` a `resultados\<fecha>-hyperv-<script>-xxxx\salida\` y
deja la VM apagada.

| Parámetro | Qué hace |
|---|---|
| `-Script`, `-Incluir`, `-Argumentos`, `-Cuenta`, `-PowerShell7` | igual que en `laboratorio.ps1` |
| `-TiempoLimite` | segundos después de restaurar: copia, fases, reinicios y resultados. 900 por defecto |
| `-ConRed` | conecta el adaptador a `-Conmutador` (`Default Switch`). Sin esto, el adaptador está desconectado |
| `-Reinicios N` | cuántas veces se puede reiniciar la VM a mitad de la prueba. 0 por defecto |

Códigos de salida y `estado` del JSON: los mismos que `laboratorio.ps1` (0 `ok`, 1 `script_fallo`, 2 `cortado`,
3 `ocupado`, 4 `error_laboratorio`), salvo el 5, que acá es `vm_prendida`. El JSON suma `fases`, `reinicios`,
`segundos_restaurar` y `segundos_script`.

### Reiniciar a mitad de la prueba

`OPTLAB_FASE` vale 1 en la primera corrida. Si el script termina con **3010** (el código de Windows para «hace
falta reiniciar») y quedan reinicios, la VM se reinicia de forma ordenada y el script corre de nuevo con
`OPTLAB_FASE=2`, y así. Si el script reinicia la VM por su cuenta, también se sigue con la fase siguiente.
Lo que se escribe en el disco sobrevive; la consola de cada fase queda en `consola.txt`, `consola-fase2.txt`…
Ejemplo: `pruebas\reinicio.ps1`, con `-Reinicios 1`.

## El control

`vm\control.psm1` acepta dos laboratorios. En esta VM, en lugar de las tres señales propias de Sandbox, pide
la marca que deja nuestra instalación (`HKLM\SOFTWARE\OptLabHyperV\Id`) y que Hyper-V diga que la VM se llama
`OptLab-…` (`HKLM\SOFTWARE\Microsoft\Virtual Machine\Guest\Parameters`). Firmware de VM, sesión vigente del
lanzador y huella distinta de la PC se piden en los dos.

## Pruebas

| Prueba | Qué mira |
|---|---|
| `pruebas\vacia.ps1` | nada: mide lo que tarda el laboratorio |
| `pruebas\humo.ps1` | build 26300, edición Professional, apps aprovisionadas, `Get-WindowsOptionalFeature`, hibernación, TPM, arranque seguro, entrada de solo lectura |
| `pruebas\reinicio.ps1` | reinicio a mitad de la prueba, pedido con 3010 o hecho por el script (`-Argumentos -Solo`) |
