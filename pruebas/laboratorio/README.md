# Laboratorio

Corre un script en una máquina virtual descartable de Windows Sandbox y trae el resultado. Todo lo que
escribe en el sistema se prueba acá y no en la PC (P-14, regla 6 del PLAN).

## Usarlo

Desde la raíz del repo:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\laboratorio\pruebas\humo.ps1
```

Crea la VM, copia el script, lo corre como administrador, trae los resultados y destruye la VM. Tarda unos
35 segundos, sin abrir ninguna ventana. No pide administrador en la PC.

| Parámetro | Qué hace |
|---|---|
| `-Script` | el `.ps1` a correr, dentro del repo |
| `-Incluir a,b` | otras rutas del repo que necesita. **Solo se copia lo que se pide** |
| `-Argumentos "-X 1"` | argumentos para el script |
| `-Cuenta` | `administrador` (por defecto): cuenta local elevada con su `HKU\<SID>` cargado. `sistema`: LocalSystem, 8 s más rápido |
| `-TiempoLimite` | segundos para todo; 600 por defecto |
| `-ConRed` | con red. Sin esto, la VM no tiene ningún adaptador |
| `-PowerShell7` | usa PowerShell 7.7.1, también en los procesos que lanzan los ensayos. Necesita el paquete: ver `paquetes/LEEME.md` |
| `-Limpiar` | solo, sin `-Script`: cierra las VM del laboratorio que quedaron abiertas si se mató el lanzador |

Escribe un JSON por pantalla, y el mismo en `resultados\<fecha>-<script>\laboratorio.json`:

| Código de salida | `estado` | Qué pasó |
|---|---|---|
| 0 | `ok` | el script terminó con 0 |
| 1 | `script_fallo` | el script terminó con otro código (`codigo_script`) |
| 2 | `cortado` | se agotó el tiempo, o la salida pasó los 512 MB |
| 3 | `ocupado` | ya hay un Sandbox abierto. Windows admite uno solo; nunca se toca el ajeno |
| 4 | `error_laboratorio` | falta un archivo, no arrancó la VM u otro problema del laboratorio |
| 5 | `vm_abierta` | no se pudo cerrar la VM |

## Escribir una prueba

El script encuentra el repo en `$env:OPTLAB_REPO`, con las mismas rutas relativas, y deja lo que quiera
devolver en `$env:OPTLAB_SALIDA`, que aparece en `resultados\...\salida\`. Lo que imprime queda en `consola.txt`.
Si escribe `resultado.json` sin horas, SID ni otros datos que cambien, `resultado_sha256` sirve para comparar
dos corridas.

**Toda prueba que escribe empieza con estas tres líneas:**

```powershell
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\laboratorio\vm\control.psm1" -Force   # la ruta, según dónde esté la prueba
Assert-Laboratorio
```

La primera importa: sin ella, si la ruta del módulo está mal, PowerShell avisa y sigue de largo.

## El control de seguridad

`vm/control.psm1` deja seguir solo si se cumplen **las seis** señales. Si falta una, o no se puede leer,
**termina el proceso** con código 86. No lanza una excepción, porque un `try/catch` la taparía.

| Señal | En la VM | En una PC |
|---|---|---|
| `ContainerType` de Windows | 4 | no existe |
| fabricante y modelo del firmware | Microsoft, Virtual Machine | los de la PC |
| `CExecSvc`, el agente de Sandbox | corriendo | no existe |
| perfil de la cuenta propia de Sandbox (SID terminado en 504) | existe | no existe |
| sesión del lanzador en `C:\OptLab\entrada` | vigente | no existe |
| huella del equipo distinta de la de la PC que lanzó | distinta | igual |

El programa que carga el módulo también se cierra: no lo importes en una consola que quieras conservar. Para
preguntar sin cortar, por ejemplo para saltear pruebas en la PC, cargá `. vm\senales.ps1` y usá
`(Test-Laboratorio).EsLaboratorio`. Eso **no protege**: solo responde.

El control evita accidentes. No frena a alguien que edite el módulo o reemplace sus funciones a propósito.

## Pester

Windows trae Pester 3.4.0 y también está en la VM, así que corre sin descargar nada. Un ejemplo, en
`pruebas/pester-ejemplo/`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\laboratorio\vm\pester.ps1 -Incluir pruebas\laboratorio\pruebas\pester-ejemplo -Argumentos "-Ruta pruebas\laboratorio\pruebas\pester-ejemplo"
```

- La versión 3.4.0 se escribe `Should Be`, **sin guion**. `Should -Be` es de la 4 en adelante y acá falla.
- El encabezado del control va arriba del `Describe`.
- Termina mal si una prueba falla, se saltea, queda pendiente o no da resultado, y también si un archivo no
  carga, no tiene ninguna prueba o corre menos pruebas que los `It` que tiene escritos (por ejemplo, por un `exit`).
- Para permitir que una no corra hay que nombrarla: `-Permitidas <archivo del repo>`, con una por línea, escrita
  `Describe > Context > It`. Ejemplo: `pruebas/pester-falsos/permitidas.txt`.

Para el motor: `-Incluir pruebas\pester,src\powershell,catalogo -Argumentos "-Ruta pruebas\pester"`.

## Otras cuentas

`vm/cuentas.psm1` crea cuentas y corre programas con ellas, por ejemplo para RF-05: `New-CuentaLab`,
`Start-ComoCuenta`, `Wait-ComoCuenta`. Ejemplo: `pruebas/control-en-vm.ps1`.

## Límites

- La VM es Windows 11 **Enterprise, compilación 26100**; la PC es Pro 26300. No sirve para probar diferencias
  entre ediciones o compilaciones.
- Defender está desactivado en la VM, de fábrica.
- El portapapeles compartido está cerrado **por configuración** (`ClipboardRedirection` en `Disable`). No está probado:
  habría que leer o pisar el portapapeles de la persona. Lo mismo vale para impresoras, audio y video. Lo que sí se
  prueba es que no hay adaptadores de red y que la carpeta de entrada es de solo lectura.
- UAC viene apagado (`EnableLUA` = 0) y no hay escritorio: no se puede probar el pedido de administrador, un
  administrador sin elevar ni la interfaz gráfica.
- No se puede reiniciar ni simular un corte de luz: la VM se destruye.
- Lo que vuelve son datos. El lanzador los lee con tope de tamaño y nunca los ejecuta; no lo hagas tampoco.

## Comprobar el laboratorio

| Comando (`powershell -NoProfile -ExecutionPolicy Bypass -File ...`) | Qué comprueba | Tarda |
|---|---|---|
| `pruebas\laboratorio\pruebas\control-en-pc.ps1` | en la PC, que el control se niega, con una escritura simulada | 2 min |
| `pruebas\laboratorio\pruebas\lanzador.ps1` | los códigos de salida, que no hay red, que la entrada es de solo lectura, Pester, que el control deja pasar en la VM y que un fallo provocado nunca da `ok` | 10 min |
| `pruebas\laboratorio\foto-pc.ps1 -Guardar a.json`, y después `-Comparar a.json` | que la PC quedó igual. Solo lee | 1 min |

`pruebas\fallos-provocados.ps1` es la parte de los fallos, y corre en la VM: ensayos con casos fallados, faltantes o que
se cortan, pruebas de Pester que no corren y un adaptador de red simulado.

Los ensayos de escritura del contrato están en `ensayos/` y sus resultados en `ENSAYOS.md`.
