# Reglas para el catálogo (sesión A)

No es asesoramiento legal. Fundamento en [`analisis.md`](analisis.md); datos legibles por máquina en [`fuentes.json`](fuentes.json) (campo `permitido_tomar` de cada fuente).

Decisiones del usuario que aplican estas reglas (BACKLOG, "Decisiones del usuario"): código **GPL-3.0-or-later**, nunca cerrado ni comercial (P-04); catálogo de hechos **CC0**, sin exigir atribución (P-08); **ningún código ni texto se copia literal de una fuente** (P-08, RF-13); tiny11builder entra solo como fuente de hechos (P-06); HoneCtrl está excluido por completo (P-05); no se pide permiso a nadie (P-06); se publica desde Argentina (P-07).

## Qué se toma y qué no

| Se puede tomar (hechos, uno por uno) | Nunca se toma (de ninguna fuente, tampoco de las MIT) |
|---|---|
| Colmena, clave, nombre, tipo y dato de un valor de registro | Código literal: funciones, scripts, líneas de comando como texto, YAML o JSON ejecutable |
| Nombre de un servicio y tipo de inicio | Textos: títulos, descripciones, advertencias, comentarios, traducciones o paráfrasis cercanas |
| Ruta de una tarea programada y estado | Categorías, orden, agrupación, presets ("recomendado", "estricto"), niveles de riesgo |
| Nombre de paquete appx, característica o capacidad | Binarios, tipografías, iconos, logos, fondos, marcas |
| Ruta de archivo o carpeta que se borra o modifica | Archivos de configuración enteros o por bloques (`.reg`, `.cfg`, `.ini`, `.xml`, `.json`, `.yaml`) |
| Herramienta de Windows invocada y sus parámetros, como datos | Listas de terceros (`winapp2.ini`, listas de dominios o `hosts`) |
| Restricción de versión o edición observada en la fuente | |

Un dato dentro de un archivo de configuración es un hecho; el archivo no. Para listas de dominios o direcciones, tomar solo las que Microsoft documente como propias.

## Reglas obligatorias

**R1. Guardar datos, no texto de la fuente.** Cada opción se representa con campos estructurados. El motor genera el comando desde esos campos. La invocación única de una herramienta estándar (`sc.exe config X start= disabled`, `schtasks /Change ... /Disable`) se guarda como datos.

**R2. Nombres y descripciones propios.** Se redactan a partir de los datos (qué cambia y qué efecto tiene), sin tener el texto de la fuente a la vista.

**R3. Taxonomía propia.** Temas, orden, presets y niveles de riesgo se definen en este proyecto con criterios propios. **No se registra en qué preset o categoría tiene cada fuente una opción**, ni como evidencia: acumulado, eso reconstruye su selección.

**R4. Procedencia obligatoria en cada átomo**, una entrada por fuente que lo respalda. Nombres según el contrato (ADR 0010):

| Campo del contrato | Contenido |
|---|---|
| `proyecto` | `id` de `fuentes.json` |
| `commit` | SHA de 40 caracteres |
| `archivo` | ruta dentro del repo |
| `linea` | `desde`–`hasta` |
| `opcion` | identificador de la opción en el proyecto. Es un nombre técnico (función, clave, id): no usar el título o la descripción visible de la fuente |
| `spdx` | licencia **efectiva** de esa ruta (aplicar `excepciones`). Informa de dónde salió el hecho; no es la licencia del átomo |
| `clase` | `hecho` \| `codigo_propio`. `codigo_copiado` y `texto_copiado` están prohibidas |

La `url` se deriva y la fecha de extracción va en el manifiesto de la corrida: E está de acuerdo con el ADR 0010 en los dos puntos.

**Respaldo de Microsoft (RF-14):** además de los proyectos, se registra la documentación oficial del hecho, con las condiciones de R13. El contrato v1 todavía no tiene cómo expresarlo (pendiente en T-004).

**R5. Mismo commit que la auditoría.** Extraer en los SHA de `fuentes.json`. Si se usa otro, pedir a la sesión E que vuelva a leer la licencia en ese SHA. En ReviOS está **prohibido** ir antes del commit `637a016ffc` (era NC). En tiny11builder, anotar también la rama.

**R6. Átomos `comando` (código propio).** Solo cuando el hecho no se puede expresar con un tipo estructurado (P-09). El código lo redacta el proyecto, siempre, cualquiera sea la licencia de la fuente. Procedimiento:

1. **Ficha de hechos:** anotar qué estado queda en el sistema (objetivo, valor, condiciones), sin copiar líneas ni comentarios.
2. **Buscar el respaldo de Microsoft** (R13) y preferir su interfaz documentada (cmdlet, método, herramienta).
3. **Escribir desde la ficha y la documentación, sin el original abierto.** Si el extractor es un agente, la extracción produce solo la ficha y la redacción parte de ella.
4. `clase: codigo_propio`.

Renombrar variables, reordenar líneas o traducir mensajes del original **no** es redactar: sigue siendo copia.

Ejemplo (el "antes" es **ficticio**, escrito para esta regla; no sale de ninguna fuente):

```powershell
# ANTES: lo que podría traer una fuente
function Disable-NetBiosTurbo {
    Write-Host "Apagando NetBIOS para ganar ping..." -ForegroundColor Cyan
    $root = "HKLM:\SYSTEM\CurrentControlSet\services\NetBT\Parameters\Interfaces"
    $n = 0
    foreach ($i in Get-ChildItem $root) {
        try { Set-ItemProperty -Path "$root\$($i.PSChildName)" -Name NetbiosOptions -Value 2; $n++ }
        catch { Write-Warning "No pude con $($i.PSChildName)" }
    }
    Write-Host "Listo: $n placas optimizadas"
}
```

Ficha de hechos: desactiva NetBIOS sobre TCP/IP en los adaptadores de red; el ajuste es por adaptador; el valor que desactiva es 2. La promesa de "ganar ping", el nombre, los mensajes y la estructura no son hechos útiles y se descartan.

```powershell
# DESPUÉS: redactado desde la ficha y el método documentado por Microsoft
$adaptadores = Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE'
$adaptadores | Invoke-CimMethod -MethodName SetTcpipNetbios -Arguments @{ TcpipNetbiosOptions = [uint32]2 }
```

Respaldo: [método `SetTcpipNetbios`](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/settcpipnetbios-method-in-class-win32-networkadapterconfiguration). No son equivalentes: la versión propia actúa solo sobre adaptadores con IP habilitada. Esa diferencia se decide mirando el hecho, no el original. El ejemplo muestra el método de redacción; no se probó sobre adaptadores reales ni es un átomo del catálogo.

**R7. Nada copiado en ningún lugar del repo.** No hay carpeta `codigo/<SPDX>/` ni fragmentos "separados por licencia". Vale para `catalogo/`, el motor, la GUI, las pruebas y sus datos de ejemplo.

**R8. HoneCtrl (`honectrl`): excluido (P-05, decisión final).** No es fuente ni pista: no se lee, no se extrae y ningún átomo lo lleva en su procedencia, ni como única fuente ni como secundaria. Su entrada en `fuentes.json` (`activa: false`) es solo el registro de la auditoría; las fuentes activas son 14. Motivo en [`analisis.md`](analisis.md#3-honectrl-excluido).

**R9. tiny11builder: solo hechos** (P-06). Sus comandos nunca entran como átomos `comando`; si hace falta código, se redacta según R6 con respaldo de Microsoft.

**R10. No copiar binarios, fuentes tipográficas, iconos, logos, fondos ni listas de terceros** (todo lo que `excepciones` marca `prohibido`, y en general cualquier `.exe/.dll/.cab/.zip/.bin/.ttf`). Para descargas en ejecución, guardar URL y hash, no el contenido.

**R11. Atlas:** extraer solo de `package/Executables`.

**R12. La cabecera manda.** Si un archivo nombra otro autor o licencia (por ejemplo `plugins/Super_God_Mode.ps1` en xd-AntiSpy, GPL-3.0), actualizar `excepciones` y usar ese `spdx`.

**R13. Documentación de Microsoft: se usa como respaldo del hecho, no como texto.**

| Condición | Motivo |
|---|---|
| Tomar solo el hecho y enlazar la página. No copiar frases, tablas, descripciones ADML ni código de ejemplo | Aun cuando la licencia es abierta ([CC BY 4.0](https://github.com/MicrosoftDocs/windowsserverdocs/blob/d267993fea359898cf2d0b5ffe6b4c9afb3abac7/LICENSE) en algunos repos), copiar exige atribución, incompatible con P-08 |
| Registrar qué se consultó: URL, identificador (directiva, cmdlet, método) y versión (commit que publica la página, o versión de la plantilla ADMX / build de Windows) | Trazabilidad y reproducibilidad |
| No redistribuir archivos `.admx` / `.adml` ni ayuda descargada | No son material del proyecto |
| Preferir páginas cuyo fuente es público bajo CC BY 4.0 ([PowerShell-Docs](https://github.com/MicrosoftDocs/PowerShell-Docs/blob/7807d45376c932941f7b10b2ca7199785458463d/LICENSE.md), [windowsserverdocs](https://github.com/MicrosoftDocs/windowsserverdocs/blob/d267993fea359898cf2d0b5ffe6b4c9afb3abac7/LICENSE), [windows-driver-docs](https://github.com/MicrosoftDocs/windows-driver-docs/blob/9200c269a81be4c37b92a989e67b0dc64833b7eb/LICENSE)) cuando digan lo mismo | El resto de Learn queda bajo sus [términos de uso](https://learn.microsoft.com/en-us/legal/termsofuse), ver `analisis.md` §4 |

Si una página no documenta exactamente la clave o el valor (documenta la directiva o el método, no el registro), el respaldo se registra por lo que sí dice, y el dato de registro sigue apoyado en el proyecto o en la observación del laboratorio.

**R14. Extracción por fuente, medida.** Cada corrida informa, por fuente: átomos en los que figura; porcentaje de las opciones de esa fuente (en el commit auditado) que terminaron en el catálogo; átomos cuyo **único** respaldo es esa fuente (sin otro proyecto ni Microsoft). No hay un umbral legal conocido: los números son para que la orquestadora y el usuario decidan.

## ¿Puede el catálogo entero ser CC0?

**Sí en cuanto a código y textos, si se cumplen R1–R13.** Queda una reserva que las reglas reducen pero no eliminan: la extracción sustancial de una sola fuente.

| Contenido | ¿Entra? | Licencia efectiva |
|---|---|---|
| Átomos de datos (todos los tipos estructurados), `clase: hecho` | sí | CC0-1.0 |
| Átomos `comando`, `clase: codigo_propio` | sí | CC0-1.0 |
| Textos propios del catálogo (`atomo.*`, `tema.*`) | sí | CC0-1.0 |
| Procedencia (ids, rutas, líneas, URLs) | sí | CC0-1.0 |
| `codigo_copiado`, `texto_copiado` | **no** | — |
| Cualquier cosa de una fuente `excluido` (R8) | **no** | — |
| Motor, GUI, herramientas, pruebas y textos de interfaz (`ui.*`, `error.*`) | no son catálogo | GPL-3.0-or-later |

Qué rompe el CC0:

1. **Código o texto copiado**, aunque sea de una fuente MIT (exige su aviso) o de documentación CC BY (exige atribución). GPL, AGPL y BY-SA además imponen copyleft.
2. **Traducir o parafrasear de cerca** una descripción: es una obra derivada.
3. **Replicar la selección o la organización** de una fuente: sus categorías, su orden o sus presets.
4. **Extracción sustancial de una sola fuente.** Aunque cada dato sea un hecho, tomar casi todas las opciones de una colección puede alcanzar su derecho de compilación o, en la UE, el derecho sobre bases de datos. CC0 solo renuncia a derechos **propios**: [no despeja los de terceros](https://creativecommons.org/publicdomain/zero/1.0/legalcode.en). El plan de extraer las 14 fuentes completas (etapa 4) hace que este riesgo exista por diseño; mezclar fuentes, respaldar en Microsoft y organizar con criterio propio lo reduce.
5. **Aportes de terceros sin CC0.** Quien contribuya al catálogo tiene que aceptar publicarlo como CC0.

Los textos de interfaz (`ui.*`, `error.*`) van en GPL-3.0-or-later porque son parte del programa (criterio confirmado por la orquestadora).

CC0 tampoco cubre marcas ni patentes, ni da garantías.

## Validaciones automáticas (para que sea medible)

El build del catálogo debe fallar si:

1. un átomo no tiene procedencia completa (R4);
2. `commit` no coincide con el de `fuentes.json` para esa fuente;
3. `spdx` no coincide con el efectivo de la ruta;
4. hay una procedencia con `clase` `codigo_copiado` o `texto_copiado`;
5. hay un archivo de una fuente, o un bloque copiado, dentro del repo;
6. un texto propio comparte **8 o más palabras consecutivas** con un texto de una fuente o de Microsoft (umbral convencional nuestro, no legal; detecta copias, no traducciones);
7. un artefacto generado (script, `.exe`, release) no incluye la licencia y los avisos obligatorios de `NOTICE.md`;
8. hay una procedencia con un proyecto cuyo `permitido_tomar.estado` no es `solo_hechos`.

Ninguna validación detecta todo (una traducción o un comando reescrito de cerca pasan): la revisión de la sesión R compara una muestra contra la fuente.

## Informe por extracción

Por fuente: átomos totales, por `clase`, rechazados, con respaldo de Microsoft (RF-14) y las tres cifras de R14.
