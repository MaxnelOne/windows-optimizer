# Motor PowerShell

Lee el catálogo, muestra las opciones compatibles, las aplica con respaldo y las revierte. Anda en Windows
PowerShell 5.1 y en PowerShell 7. Por ahora solo conoce el tipo `registro`, sin `eliminar_clave`.

## Abrirlo

En simulación: lee el equipo, muestra lo que haría y no cambia nada. No pide administrador.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File src\powershell\Optimizador.ps1 -Simular
```

De verdad: doble clic en `Optimizador.cmd`. Pide administrador y aplica los cambios a la cuenta que lo abrió.

## Cómo está armado

| Parte | Qué hace |
|---|---|
| `Optimizador.ps1`, `Optimizador.cmd` | abren el programa |
| `interfaz/` | la consola. Todo texto sale de una clave `ui.*`, `error.*` o del catálogo |
| `motor/` | la lógica: catálogo, filtro, plan, registro, respaldo, aplicar y revertir |
| `motor/sistema.ps1` | arma el equipo, real o simulado, que usa la lógica |
| `nativo/Datos.cs` | JSON canónico y validador de esquemas |
| `nativo/Sistema.cs` | lo único que escribe en el registro y en el disco |
| `nativo/Simulado.cs` | registro y disco en memoria, para la simulación y las pruebas |

Lo que el contrato no termina de definir está en [PENDIENTES-CONTRATO.md](PENDIENTES-CONTRATO.md).

## Probarlo

Todas las pruebas, en las dos versiones de PowerShell. No escriben en el registro ni en el sistema:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\pester\correr.ps1
```

Aplicar y revertir de verdad, dentro de la VM del laboratorio:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\pester\vm\ida-y-vuelta.ps1 -Incluir src\powershell,catalogo
```
