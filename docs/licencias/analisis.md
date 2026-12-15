# Análisis de licencias y procedencia

> **Esto no es asesoramiento legal.** Lo escribió un agente de IA leyendo los archivos de licencia y textos públicos. Todo lo marcado **[ABOGADO]** (lista completa en §7) necesita revisión profesional antes de publicar.

Auditoría original: 2026-12-14. Actualizado con las decisiones del usuario: 2026-12-15. Datos por proyecto, con commit fijado y URLs permanentes: [`fuentes.json`](fuentes.json). Reglas operativas: [`reglas-para-el-catalogo.md`](reglas-para-el-catalogo.md).

## 1. Decidido (ya no se discute acá)

| Decisión | Contenido | Origen |
|---|---|---|
| Licencia del código | GPL-3.0-or-later. Nunca versión cerrada ni comercial | P-04 |
| Licencia del catálogo de hechos | CC0-1.0, sin exigir atribución | P-08, RF-13 |
| Copia | Ningún código ni texto se copia literal de una fuente; los comandos los redacta el proyecto | P-08, RF-13 |
| Fuente preferida | Microsoft como respaldo del hecho; los proyectos, para descubrir | RF-14 |
| tiny11builder | Solo hechos | P-05, P-06 |
| HoneCtrl | Solo hechos, **salvo** que sus términos restrinjan el uso de la información: en ese caso, excluido | P-05 |
| Permisos | No se pide permiso a nadie | P-06 |
| País de publicación | Argentina (Ley 11.723) | P-07 |

Como no se copia código, pierden efecto la condición de P-04 sobre mezclar código de Optimizer o Atlas (GPL-3.0-only) y las obligaciones de copyleft, atribución y aviso de cambios de las fuentes. El proyecto puede ser y mantenerse "or-later".

## 2. Fuentes

| Proyecto | Licencia (SPDX) | Commit auditado | Qué se toma |
|---|---|---|---|
| hellzerg/optimizer | GPL-3.0-only¹ | `061cb20b92` | Hechos |
| ChrisTitusTech/winutil | MIT | `7a08b9683b` | Hechos |
| undergroundwires/privacy.sexy | AGPL-3.0-only¹ | `7b956f3d8c` | Hechos |
| farag2/Sophia-Script-for-Windows | MIT | `db34c48d56` | Hechos |
| Raphire/Win11Debloat | MIT | `4e9da4c913` | Hechos |
| bleachbit/bleachbit | GPL-3.0-or-later | `ba3e134e72` | Hechos |
| meetrevision/playbook | CC-BY-SA-4.0 | `c9cdbd1b7d` | Hechos |
| auraside/HoneCtrl (hoy `auraside/Hone`) | términos propios, no libre | `440c4305cd` | **Nada hasta resolver (§3)** |
| builtbybel/ThisIsWin11 | MIT | `24e8f2a0bf` | Hechos |
| builtbybel/BloatyNosy | MIT | `489a9de326` | Hechos |
| builtbybel/xd-AntiSpy | MIT (un plugin GPL-3.0) | `22496d690f` | Hechos |
| Sycnex/Windows10Debloater | MIT | `a48b4d8dc5` | Hechos |
| W4RH4WK/Debloat-Windows-10 | Beerware | `73c226b981` | Hechos |
| ntdevlabs/tiny11builder | **ninguna** | `38f7ab6b1f` | Hechos |
| Atlas-OS/Atlas (`package/Executables`) | GPL-3.0-only¹ | `b0b090c5eb` | Hechos |

¹ El repo trae el texto de la licencia sin decir "or later"; se registra `-only` por prudencia ([GPL §14](https://www.gnu.org/licenses/gpl-3.0.html#section14)). Sin copia de código, la diferencia no tiene efecto práctico.

## 3. Hone: veredicto

**`dudoso`.** No lo resuelve esta sesión. Mientras tanto no se extrae nada (regla R8).

### Licencia del repo (commit auditado)

[LICENSE completa](https://github.com/auraside/Hone/blob/440c4305cd490a0319f51614a77715a6ad8f0977/LICENSE), con el mismo contenido sustancial en sus 2 versiones anteriores (solo cambia cómo se nombra al titular). **Ninguna cláusula menciona análisis, ingeniería inversa, extracción de datos ni uso de información.** Lo más cercano:

| Cláusula | Cita | Qué restringe |
|---|---|---|
| [1, L3](https://github.com/auraside/Hone/blob/440c4305cd490a0319f51614a77715a6ad8f0977/LICENSE#L3) | "for commercial purposes" | el uso comercial **del software** o derivados |
| [2, L5](https://github.com/auraside/Hone/blob/440c4305cd490a0319f51614a77715a6ad8f0977/LICENSE#L5) | "may not modify, adapt, or build upon" | derivar del software |
| [4, L9](https://github.com/auraside/Hone/blob/440c4305cd490a0319f51614a77715a6ad8f0977/LICENSE#L9) | "for patent-related purposes" | el uso **del software** con fines de patentes |
| [final](https://github.com/auraside/Hone/blob/440c4305cd490a0319f51614a77715a6ad8f0977/LICENSE#L19) | reclama "data compilations" | propiedad sobre la compilación, no sobre cada dato |

Leída sola, esta licencia daría `solo_hechos`.

### Términos de uso de hone.gg

[Copia archivada del 2026-12-07](https://web.archive.org/web/20261207063339/https://hone.gg/terms) (vigente en [hone.gg/terms](https://hone.gg/terms) al 2026-12-15). Definen "Site" incluyendo "any Hone software" (preámbulo). Para el software que se descarga del sitio, la sección "Use of Content" dispone:

- "personal, noncommercial home use only";
- prohíbe "decompile, reverse engineer, disassemble or otherwise reduce", salvo lo que permita la ley aplicable o las licencias de componentes de terceros.

Y "Use and Content Restrictions" agrega que no se hará ingeniería inversa del código fuente del "Site". Esto sí restringe el **análisis**, no solo la copia.

### De qué depende

1. **Si esos términos alcanzan a los archivos del repo de GitHub.** A favor: "any Hone software" es amplio. En contra: la cláusula del software habla de descargas "on the Site"; el repo trae su propia LICENSE, que no remite a hone.gg.
2. **Si anotar un valor de un archivo de texto plano** es "ingeniería inversa" o un uso distinto del "personal ... home use".
3. **Si una aceptación por navegación o descarga obliga** en Argentina. **[ABOGADO]**

Si la respuesta a 1 es sí, corresponde `excluido` (criterio ya fijado en P-05). Si es no, `solo_hechos`.

### Cuánto se pierde al excluirlo

Casi nada. En los 13 commits de la historia del repo **no hay ningún script** (`.bat`, `.cmd`, `.ps1`): el código de HoneCtrl nunca estuvo ahí. En el commit auditado hay 19 `.cfg`, 5 `.exe`, 3 `.ini`, 2 `.reg` (preferencias de Sony VEGAS Pro), un `.usf`, un `.veg`, el README y la LICENSE. P-05 ya prohíbe usar los `.cfg`, `.ini`, `.usf`, `.veg` y binarios. **Recomendación (no decisión): excluirlo.**

## 4. Lo que sigue siendo interpretación legal

### Tomar hechos

- El derecho de autor protege la expresión, no los procedimientos ni los métodos: [Ley 11.723 art. 1](https://www.argentina.gob.ar/normativa/nacional/ley-11723-42755/actualizacion) (país de publicación); también [17 U.S.C. §102(b)](https://www.law.cornell.edu/uscode/text/17/102), [Directiva 2009/24/CE art. 1.2](https://eur-lex.europa.eu/eli/dir/2009/24/oj) y [Feist v. Rural](https://www.law.cornell.edu/supremecourt/text/499/340).
- **Consecuencia:** tomar hechos aislados no activa, en principio, obligaciones de las licencias de las fuentes. Que un comando de una línea sea "hecho" y no código protegido sigue siendo criterio nuestro. **[ABOGADO]**

### La compilación

- La Ley 11.723 art. 1 incluye "las compilaciones de datos o de otros materiales" entre las obras. Lo que se protege es la forma de la compilación (selección, organización), no cada dato. No encontramos en la ley un derecho aparte sobre la inversión en una base de datos. **[ABOGADO]**
- En la UE sí existe ([Directiva 96/9/CE art. 7](https://eur-lex.europa.eu/eli/dir/1996/9/oj)): impide extraer una parte sustancial de una base. Protege a fabricantes vinculados a la UE, y publicar desde Argentina no quita que se reclame donde se distribuye. CC BY-SA 4.0 lo trata en su [§4](https://creativecommons.org/licenses/by-sa/4.0/legalcode.en#s4). Extraer casi completas las colecciones de privacy.sexy, ReviOS o winutil es el escenario de riesgo. **[ABOGADO]**

### Términos de uso que restringen el uso de información

- **Hone:** ver §3.
- **Microsoft Learn:** sus [términos](https://learn.microsoft.com/en-us/legal/termsofuse) limitan a uso personal y no comercial, "Unless otherwise specified", y nombran la "information" obtenida de los servicios. Las páginas publicadas desde repos CC BY 4.0 lo especifican distinto. Policy CSP, la ayuda de los cmdlets de Windows y la documentación Win32 se publican desde repos privados y no verificamos para ellas una licencia abierta. Apoyamos su uso en que los hechos no se protegen y en que solo se enlaza. **Es la misma clase de cláusula que motiva el criterio sobre Hone: conviene que el usuario la conozca antes de tratar a las dos fuentes distinto.** **[ABOGADO]**

### Lo que no autoriza ninguna fuente sin licencia

tiny11builder no tiene licencia ([NOTICE.md](https://github.com/ntdevlabs/tiny11builder/blob/38f7ab6b1f177098c026a19b73ec84bca9c4b874/NOTICE.md)): publicar en GitHub solo da derecho a ver y bifurcar dentro de GitHub ([ToS §D.5](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service#5-license-grant-to-other-users); [choosealicense](https://choosealicense.com/no-permission/)). Alcanza para leer hechos, nada más.

## 5. Obligaciones que quedan al no copiar

| Sobre | Obligación |
|---|---|
| Las 15 fuentes | Ninguna por derecho de autor, con las reservas de §3 y §4. Agradecerles es voluntario |
| El propio proyecto (GPL-3.0-or-later) | Publicar `LICENSE` y los avisos; si se distribuye un `.exe`, el fuente correspondiente ([§6](https://www.gnu.org/licenses/gpl-3.0.html#section6)). Obliga a quien redistribuya |
| El catálogo (CC0-1.0) | Ninguna para quien lo use. Incluir el [texto CC0](https://creativecommons.org/publicdomain/zero/1.0/legalcode.en) junto al catálogo |
| Dependencias (.NET, NuGet, módulos) | Las de sus licencias; verificar que sean compatibles con GPL-3.0 |
| Marcas | No usar nombres ni logos de modo que sugiera afiliación |

La tabla de obligaciones por licencia de cada fuente queda en `fuentes.json` como referencia: solo se activaría si cambiaran las decisiones y se copiara algo. En ese caso hay que rehacer este análisis antes, y el catálogo dejaría de poder ser CC0 entero.

Sobre `irm | iex`: el usuario recibe el programa sin archivos al lado. Lo prudente es una cabecera con licencia y URL en el script, y `LICENSE` y `NOTICE.md` completos en el lugar de descarga. **[ABOGADO]**

## 6. Hallazgos que siguen importando para la extracción

- **ReviOS:** hasta el 2025-10-03 era CC BY-**NC**-SA. No usar commits anteriores a `637a016ffc`.
- **Atlas:** `package/Executables` tiene la misma licencia que el repo, pero incluye binarios de terceros ([inventario](https://github.com/Atlas-OS/Atlas/blob/b0b090c5ebb2b8c123bada1ebabd5adc829b03d1/package/Executables/AtlasModules/README.md)).
- **tiny11builder:** la rama por defecto es `winui-preview`, no `main`.
- **xd-AntiSpy:** `plugins/Super_God_Mode.ps1` es de ThioJoe (GPL-3.0) dentro de un repo MIT.
- **winutil:** una opción descarga una lista de bloqueo de un repo sin licencia; `react-bits` lleva Commons Clause; `config/icons` son logos ajenos.
- **privacy.sexy:** sus descripciones citan documentación de terceros.

Alcance de la revisión: archivos de licencia, búsqueda automática de cabeceras, menciones de atribución y binarios. **No** se compararon los códigos entre sí ni contra Internet. Los términos de sitios web solo se revisaron para hone.gg y Microsoft Learn, no para los otros 14 proyectos.

## 7. Puntos que dependen de interpretación legal

1. Si los términos de hone.gg alcanzan al repo de GitHub y si obligan.
2. Si el límite de uso de Microsoft Learn alcanza a anotar hechos de sus páginas.
3. Dónde termina el hecho y empieza el código protegido (comando de una línea).
4. Protección de la selección, categorías y presets bajo la Ley 11.723.
5. Derecho sobre bases de datos de la UE ante la extracción casi completa de una colección, publicando desde Argentina.
6. Si redactar un comando a partir de una ficha de hechos, con agentes que pudieron leer el original, alcanza para que no sea obra derivada.
7. `irm | iex`: si basta una URL a la licencia.
8. .NET autocontenido y la excepción de "System Libraries" de la GPL ([§1](https://www.gnu.org/licenses/gpl-3.0.html)).
9. Uso de nombres de productos y marcas en la interfaz.
