# NOTICE: plantilla de avisos

> Plantilla. No es asesoramiento legal. Vale mientras **no se copie código ni texto** de ninguna fuente (P-08, RF-13). Al generar `NOTICE.md`: completar los `{campos}` y borrar estas notas.
>
> | Sección | ¿Obligatoria? |
> |---|---|
> | 1. Este proyecto | Sí |
> | 2. Dependencias | Sí, si se distribuye alguna |
> | 3. Marcas | No (prudencial) |
> | 4. Agradecimientos | No (voluntaria) |
>
> No hay avisos obligatorios de las fuentes: no se distribuye nada de ellas.

---

# Avisos

## 1. Este proyecto

{NOMBRE_DEL_PROYECTO}, Copyright (C) {AÑO} {TITULAR}.

- Programa: GPL-3.0-or-later; ver `LICENSE`. Código fuente de esta versión: {URL_DEL_TAG}. Se distribuye SIN NINGUNA GARANTÍA.
- Catálogo (datos, textos y comandos propios): CC0-1.0; ver {RUTA_LICENCIA_CATALOGO}. Se puede usar sin pedir permiso ni dar atribución.

## 2. Dependencias de compilación y ejecución

{Generar automáticamente (NuGet, runtime .NET, módulos PowerShell): nombre, versión, SPDX y texto de licencia.}

## 3. Marcas

Este proyecto no está afiliado a Microsoft ni a otros proyectos, ni respaldado por ellos. Windows y los demás nombres son marcas de sus titulares.

## 4. Agradecimientos (voluntario)

Estos proyectos ayudaron a descubrir ajustes de Windows. No se incluye código ni texto de ellos. Mencionarlos no es una condición de ninguna licencia, ni hace falta repetirlo al reutilizar el catálogo.

{Dejar solo las fuentes que aportaron algún átomo.}

- [hellzerg/optimizer](https://github.com/hellzerg/optimizer)
- [ChrisTitusTech/winutil](https://github.com/ChrisTitusTech/winutil)
- [undergroundwires/privacy.sexy](https://github.com/undergroundwires/privacy.sexy)
- [farag2/Sophia-Script-for-Windows](https://github.com/farag2/Sophia-Script-for-Windows)
- [Raphire/Win11Debloat](https://github.com/Raphire/Win11Debloat)
- [bleachbit/bleachbit](https://github.com/bleachbit/bleachbit)
- [meetrevision/playbook](https://github.com/meetrevision/playbook)
- [builtbybel/ThisIsWin11](https://github.com/builtbybel/ThisIsWin11)
- [builtbybel/Bloatynosy](https://github.com/builtbybel/Bloatynosy)
- [builtbybel/xd-AntiSpy](https://github.com/builtbybel/xd-AntiSpy)
- [Sycnex/Windows10Debloater](https://github.com/Sycnex/Windows10Debloater)
- [W4RH4WK/Debloat-Windows-10](https://github.com/W4RH4WK/Debloat-Windows-10)
- [ntdevlabs/tiny11builder](https://github.com/ntdevlabs/tiny11builder)
- [Atlas-OS/Atlas](https://github.com/Atlas-OS/Atlas)

{auraside/Hone no figura: en espera (regla R8). Agregarlo solo si se resuelve como `solo_hechos` y aporta algún átomo.}

---

## Cabecera para el script distribuido por `irm | iex`

```powershell
<#
 {NOMBRE_DEL_PROYECTO} {VERSION}
 Copyright (C) {AÑO} {TITULAR}
 SPDX-License-Identifier: GPL-3.0-or-later
 Catálogo incluido: CC0-1.0
 Fuente y licencia completa: {URL_DEL_TAG}
 Avisos: {URL_NOTICE}
 Este programa se distribuye SIN NINGUNA GARANTÍA.
#>
```

El empaquetado no debe quitar esta cabecera.
