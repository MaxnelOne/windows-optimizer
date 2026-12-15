# Análisis de licencias y procedencia

> **Esto no es asesoramiento legal.** Lo escribió un agente de IA leyendo los archivos de licencia y textos públicos. Todo lo marcado **[ABOGADO]** (lista completa en §8) necesita revisión profesional antes de publicar.

Fecha: 2026-12-14. (EUR-Lex responde 202 a clientes automáticos: el texto de las dos directivas se verificó en `publications.europa.eu/resource/celex/…`.) Datos por proyecto, con commit fijado y URLs permanentes: [`fuentes.json`](fuentes.json). Reglas operativas: [`reglas-para-el-catalogo.md`](reglas-para-el-catalogo.md).

## 1. Resumen

| Proyecto | Licencia (SPDX) | Commit auditado | ¿Copiar código/texto? |
|---|---|---|---|
| hellzerg/optimizer | GPL-3.0-only¹ | `061cb20b92` | Solo si el proyecto es GPL-3.0 o AGPL-3.0 |
| ChrisTitusTech/winutil | MIT | `7a08b9683b` | Sí, con aviso |
| undergroundwires/privacy.sexy | AGPL-3.0-only¹ | `7b956f3d8c` | Solo si GPL-3.0 o AGPL-3.0 (la parte sigue siendo AGPL) |
| farag2/Sophia-Script-for-Windows | MIT | `db34c48d56` | Sí, con aviso |
| Raphire/Win11Debloat | MIT | `4e9da4c913` | Sí, con aviso |
| bleachbit/bleachbit | GPL-3.0-or-later | `ba3e134e72` | Solo si GPL-3.0 o AGPL-3.0 |
| meetrevision/playbook | CC-BY-SA-4.0 | `c9cdbd1b7d` | Solo si GPL-3.0² |
| auraside/HoneCtrl (hoy `auraside/Hone`) | términos propios, no libre | `440c4305cd` | **No** |
| builtbybel/ThisIsWin11 | MIT | `24e8f2a0bf` | Sí, con aviso |
| builtbybel/BloatyNosy | MIT | `489a9de326` | Sí, con aviso |
| builtbybel/xd-AntiSpy | MIT (un plugin GPL-3.0) | `22496d690f` | Sí, con aviso; salvo `Super_God_Mode.ps1` |
| Sycnex/Windows10Debloater | MIT | `a48b4d8dc5` | Sí, con aviso |
| W4RH4WK/Debloat-Windows-10 | Beerware | `73c226b981` | Sí, con aviso |
| ntdevlabs/tiny11builder | **ninguna** | `38f7ab6b1f` | **No** |
| Atlas-OS/Atlas (`package/Executables`) | GPL-3.0-only¹ | `b0b090c5eb` | Solo si GPL-3.0 o AGPL-3.0 |

¹ El repo trae el texto de la licencia sin decir "or later"; se toma `-only` por prudencia. La GPL (§14) permite elegir cualquier versión cuando el programa **no especifica número**, pero no es claro que incluir el texto v3 equivalga a no especificar. **[ABOGADO]** ([GPL §14](https://www.gnu.org/licenses/gpl-3.0.html#section14))

² [Compatibilidad de CC](https://creativecommons.org/share-your-work/licensing-considerations/compatible-licenses/): BY-SA 4.0 → GPLv3, en un solo sentido ([FSF](https://www.gnu.org/licenses/license-list.html#ccbysa)).

## 2. Los dos casos

### (a) Tomar hechos

Un hecho es, por ejemplo: "para desactivar X se pone `HKLM\...\Nombre` = DWORD 0", "el servicio se llama `DiagTrack`", "el paquete es `Microsoft.BingNews`".

- El derecho de autor no protege ideas, procedimientos, métodos de operación ni descubrimientos: [17 U.S.C. §102(b)](https://www.law.cornell.edu/uscode/text/17/102); [Directiva 2009/24/CE art. 1.2](https://eur-lex.europa.eu/eli/dir/2009/24/oj); [Ley 11.723 art. 1 (Argentina)](https://servicios.infoleg.gob.ar/infolegInternet/anexos/40000-44999/42755/texact.htm).
- Los hechos no son originales: [Feist v. Rural, 499 U.S. 340](https://www.law.cornell.edu/supremecourt/text/499/340).
- **Consecuencia:** tomar hechos aislados no activa, en principio, ninguna obligación de las licencias de las fuentes, ni siquiera las de Hone o tiny11builder.

Lo que **sí** puede estar protegido aunque cada dato sea un hecho:

1. **La selección y disposición de una compilación**: categorías, orden, presets ("recomendado", "estricto"), niveles de riesgo. Protección "delgada" en EE. UU. ([§103(b)](https://www.law.cornell.edu/uscode/text/17/103)), y en Argentina las compilaciones de datos están en la Ley 11.723 art. 1. **[ABOGADO]**
2. **El derecho sui generis de bases de datos (UE)**: impide extraer una parte sustancial de una base con inversión sustancial ([Directiva 96/9/CE art. 7](https://eur-lex.europa.eu/eli/dir/1996/9/oj)). Aplica según quién sea el fabricante. CC BY-SA 4.0 lo trata expresamente: incluir una parte sustancial en tu base la vuelve material adaptado ([§4](https://creativecommons.org/licenses/by-sa/4.0/legalcode.en#s4)). **[ABOGADO]**
3. **Condiciones de uso contractuales**: Hone declara que usar o copiar implica aceptar sus términos ([LICENSE](https://github.com/auraside/Hone/blob/440c4305cd490a0319f51614a77715a6ad8f0977/LICENSE)). **[ABOGADO]**

### (b) Copiar código o texto expresivo

Scripts, funciones, secuencias de comandos con lógica propia, descripciones, advertencias, traducciones. Está protegido; rige la licencia de la fuente. **Traducir o parafrasear de cerca también es derivar** (Ley 11.723 art. 2 menciona traducir y adaptar): pasar al castellano la descripción de winutil no la convierte en propia.

Sin licencia no hay permiso: tiny11builder ([NOTICE.md](https://github.com/ntdevlabs/tiny11builder/blob/38f7ab6b1f177098c026a19b73ec84bca9c4b874/NOTICE.md)). Publicar en GitHub solo da derecho a ver y bifurcar dentro de GitHub ([ToS §D.5](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service#5-license-grant-to-other-users); [choosealicense](https://choosealicense.com/no-permission/)).

**Zona gris: el comando de una línea.** `sc.exe config DiagTrack start= disabled` es la única forma razonable de expresar un hecho (doctrina de fusión). Un script con condiciones, bucles, manejo de errores o comentarios es expresión. Criterio operativo (nuestro, no legal): se guarda el **dato estructurado** y el motor genera el comando; nunca se copia el texto de la fuente. **[ABOGADO]**

## 3. Obligaciones por licencia

| Licencia | Atribución | Copyleft | Aviso de cambios | Red | Patentes |
|---|---|---|---|---|---|
| MIT | copyright + permiso en toda copia ([winutil L12-13](https://github.com/ChrisTitusTech/winutil/blob/7a08b9683b053f75883619d59b4a65645e7b6284/LICENSE#L12-L13); idem en las otras MIT, ver `fuentes.json`) | no | no | no | sin cláusula |
| Beerware | conservar el aviso ([texto](https://github.com/W4RH4WK/Debloat-Windows-10/blob/73c226b9818b9cdc9d0b165f9c4603bf78268fc5/LICENSE#L1-L5)) | no | no | no | sin cláusula |
| GPL-3.0 | [§4](https://www.gnu.org/licenses/gpl-3.0.html#section4) | toda la obra basada en el programa ([§5](https://www.gnu.org/licenses/gpl-3.0.html#section5)); fuente correspondiente si se entrega binario ([§6](https://www.gnu.org/licenses/gpl-3.0.html#section6)); sin restricciones adicionales ([§10](https://www.gnu.org/licenses/gpl-3.0.html#section10)) | sí, con fecha ([§5](https://www.gnu.org/licenses/gpl-3.0.html#section5)) | no | [§11](https://www.gnu.org/licenses/gpl-3.0.html#section11) |
| AGPL-3.0 | igual ([§4](https://www.gnu.org/licenses/agpl-3.0.html#section4)) | igual ([§5](https://www.gnu.org/licenses/agpl-3.0.html#section5), [§6](https://www.gnu.org/licenses/agpl-3.0.html#section6)) | sí ([§5](https://www.gnu.org/licenses/agpl-3.0.html#section5)) | **sí** si se modifica y hay usuarios remotos ([§13](https://www.gnu.org/licenses/agpl-3.0.html#section13)) | [§11](https://www.gnu.org/licenses/agpl-3.0.html#section11) |
| CC-BY-SA-4.0 | autor, copyright, licencia, garantías, URL ([§3(a)](https://creativecommons.org/licenses/by-sa/4.0/legalcode.en#s3a)) | ShareAlike ([§3(b)](https://creativecommons.org/licenses/by-sa/4.0/legalcode.en#s3b)) | sí ([§3(a)](https://creativecommons.org/licenses/by-sa/4.0/legalcode.en#s3a)) | sin cláusula propia | no licencia patentes ni marcas ([§2(b)](https://creativecommons.org/licenses/by-sa/4.0/legalcode.en#s2b)) |
| Hone | — no hay permiso de derivar ([L3-L7](https://github.com/auraside/Hone/blob/440c4305cd490a0319f51614a77715a6ad8f0977/LICENSE#L3-L7)) | no libre; sin uso comercial | — | — | prohíbe uso relacionado con patentes ([L9](https://github.com/auraside/Hone/blob/440c4305cd490a0319f51614a77715a6ad8f0977/LICENSE#L9)) |

Notas:
- La AGPL §13 se dispara por interacción **remota a través de una red**. Un script o `.exe` local no la activa. Servir el `.ps1` desde un servidor es distribución (§4–§6), no §13. Una futura versión web o un servicio de administración remota sí la activaría.
- Ninguna licencia da derechos sobre marcas, logos o nombres.

## 4. Caso × forma de distribución

### (a) Solo hechos + redacción propia

| Forma | Obligaciones | Licencia resultante |
|---|---|---|
| Script PS en texto | ninguna por copyright | la que elijas |
| `.exe` C# | ninguna por copyright (sí las de tus dependencias NuGet y runtime) | la que elijas |
| Catálogo JSON aparte | ninguna por copyright; reservas de compilación/base de datos (§2a) | la que elijas (CC0-1.0, MIT, CC-BY-4.0…) |

### (b) Con código o texto copiado

| Fuente copiada | Script PS en texto (`irm \| iex`) | `.exe` C# | Catálogo JSON aparte |
|---|---|---|---|
| MIT / Beerware | Avisos **dentro del script** (cabecera o bloque) | Avisos embebidos y visibles (pantalla "Licencias" + `NOTICE.md` en el release) | Avisos en el JSON o en `NOTICE.md` junto a él |
| GPL-3.0 | Script entero GPL-3.0; el texto ya es el fuente; acompañar la licencia; marcar cambios | `.exe` y lo enlazado en él GPL-3.0; publicar el fuente del tag exacto junto al binario (§6d) | Los ítems copiados son GPL-3.0. Si el JSON es "mero agregado" con el motor, no contagia; si motor y datos forman una sola obra, sí. **[ABOGADO]** |
| AGPL-3.0 | Como GPL, y esa parte sigue bajo AGPL (incluida §13) | Ídem | Los ítems copiados son AGPL-3.0 |
| CC-BY-SA-4.0 | Adaptado: puede salir como GPL-3.0; literal: conserva BY-SA con atribución | Ídem | Ítems BY-SA 4.0 (o base entera adaptada si es parte sustancial y hay derecho sui generis) |
| Hone / tiny11 | prohibido | prohibido | prohibido |

Sobre agregados: la GPL distingue una "aggregate" de obras separadas de una obra mayor ([§5, último párrafo](https://www.gnu.org/licenses/gpl-3.0.html#section5); [FAQ](https://www.gnu.org/licenses/gpl-faq.html#MereAggregation)). Un motor que **ejecuta** fragmentos GPL guardados en el JSON se parece más a una sola obra que a un agregado. No diseñes contando con la separación.

Sobre `irm | iex`: el usuario recibe el programa sin archivos al lado. La GPL pide entregar copia de la licencia ([§4](https://www.gnu.org/licenses/gpl-3.0.html#section4); [por qué](https://www.gnu.org/licenses/gpl-faq.html#WhyMustIInclude)). Solución prudente: cabecera con avisos + URL en el script, y `LICENSE` y `NOTICE.md` completos en el mismo lugar de descarga. Si una URL basta o hay que embeber el texto entero es **[ABOGADO]**. Un paso de minificado no debe borrar los avisos.

## 5. Matriz de compatibilidad

¿Se puede **copiar** de la fuente a un proyecto con esta licencia?

| Fuente ↓ / Proyecto → | MIT | GPL-3.0 | AGPL-3.0 |
|---|---|---|---|
| MIT (7 proyectos + partes) | ✅ | ✅ | ✅ |
| Beerware | ✅ | ✅³ | ✅³ |
| GPL-3.0-only / -or-later (optimizer, bleachbit, Atlas) | ❌⁴ | ✅ | ✅ (combinación §13; esa parte sigue GPL) |
| AGPL-3.0 (privacy.sexy) | ❌⁴ | ⚠️ combinable (§13); esa parte sigue AGPL | ✅ |
| CC-BY-SA-4.0 (ReviOS) | ❌⁴ | ✅ solo adaptado, un sentido | ⚠️ vía GPLv3 + §13 **[ABOGADO]** |
| Hone | ❌ | ❌ | ❌ |
| Sin licencia (tiny11builder) | ❌ | ❌ | ❌ |
| MIT + Commons Clause (react-bits en winutil) | ⚠️ no usar | ❌ restricción adicional | ❌ |

³ Permisiva informal; la compatibilidad no está declarada por la FSF. **[ABOGADO]**
⁴ Se podría copiar, pero la combinación dejaría de ser distribuible "como MIT": el conjunto tendría que cumplir el copyleft.

Referencias: [matriz de la FAQ GPL](https://www.gnu.org/licenses/gpl-faq.html#AllCompatibility), [GPL §13](https://www.gnu.org/licenses/gpl-3.0.html#section13), [AGPL §13](https://www.gnu.org/licenses/agpl-3.0.html#section13), [MIT/Expat compatible con GPL](https://www.gnu.org/licenses/license-list.html#Expat).

Apache-2.0, por completitud: se comporta como MIT en esta matriz para entradas copyleft (no puede absorberlas), añade concesión expresa de patentes y es compatible hacia GPL-3.0 ([FSF](https://www.gnu.org/licenses/license-list.html#apache2)).

## 6. Recomendación

**Motor y GUI: `GPL-3.0-or-later`. Catálogo: hechos y redacción propia, con los fragmentos copiados separados y etiquetados con su licencia.**

Por qué:
1. **Margen de error.** La extracción la hacen agentes sobre 15 repos. Con MIT, un solo comando o descripción copiado de privacy.sexy, Optimizer, BleachBit o Atlas vuelve falsa la licencia del conjunto. Con GPL-3.0, lo copiado de 13 de las 15 fuentes es combinable (cumpliendo sus avisos); quedan fuera Hone y tiny11builder.
2. **Coste bajo para la distribución prevista.** El script ya es fuente. Para el `.exe` basta publicar el fuente del tag junto al binario.
3. **Coherencia con las fuentes** y protección contra redistribuciones cerradas de la herramienta, relevante en un utilitario que se ejecuta como administrador.

Riesgos de la recomendación:
- No se puede vender ni distribuir una versión **cerrada** (vender sí; cerrar no). Volver a MIT exige purgar todo lo copyleft y el permiso de cada contribuidor.
- Si entra código de optimizer o Atlas, la combinación es de hecho GPL-3.0-**only**, aunque tu código sea or-later.
- Las partes AGPL siguen siendo AGPL: una futura versión con uso remoto tendría que ofrecer fuente.
- Verificar que las dependencias del `.exe` (NuGet, runtime .NET autocontenido) sean compatibles con GPL-3.0; las bibliotecas propietarias o "solo para redistribuir" pueden chocar. La excepción de "System Libraries" ([§1](https://www.gnu.org/licenses/gpl-3.0.html)) respecto de .NET embebido es **[ABOGADO]**.

**Alternativa: MIT**, si querés poder cerrar o relicenciar. Condición: copiar código solo de MIT y Beerware, redactar todo, y que un validador lo haga cumplir. Se pierden como fuente de *código* privacy.sexy, Optimizer, BleachBit, Atlas y ReviOS (como fuente de *hechos* siguen disponibles).

**AGPL-3.0** solo aporta algo si habrá un servicio remoto. Hoy no se justifica.

**Licencia del catálogo:** mientras contenga solo hechos y texto propio, CC0-1.0 maximiza la reutilización y MIT/CC-BY-4.0 pide atribución. Si algún ítem es copiado, ese ítem lleva la licencia de su fuente y el archivo no puede declararse CC0 entero.

## 7. Procedencia: hallazgos que afectan la extracción

- **Atlas:** `package/Executables` no tiene una licencia distinta a la del repo (su `AtlasModules/LICENSE` es idéntico al de la raíz), pero contiene dos scripts adaptados de online-sxs ([GPL-3.0-only](https://github.com/Atlas-OS/Atlas/blob/b0b090c5ebb2b8c123bada1ebabd5adc829b03d1/package/Executables/AtlasModules/Scripts/Entry/Install-AtlasPackage.ps1#L3)) y binarios de terceros GPL-3.0, MIT y CC0 ([inventario](https://github.com/Atlas-OS/Atlas/blob/b0b090c5ebb2b8c123bada1ebabd5adc829b03d1/package/Executables/AtlasModules/README.md)).
- **ReviOS:** hasta el 2025-10-03 era CC BY-**NC**-SA. No usar commits anteriores a `637a016ffc`.
- **tiny11builder:** la rama por defecto es `winui-preview`, no `main`. El README legacy invita a ["add or remove anything you want"](https://github.com/ntdevlabs/tiny11builder/blob/2c14ee4369d66728b0b043c925c02d8e5a36cc76/README.md#L7), pero el [NOTICE actual](https://github.com/ntdevlabs/tiny11builder/blob/38f7ab6b1f177098c026a19b73ec84bca9c4b874/NOTICE.md) dice que no hay licencia.
- **HoneCtrl:** el repo redirige a `auraside/Hone`; en el commit auditado no está el script, solo configs y binarios.
- **xd-AntiSpy:** `plugins/Super_God_Mode.ps1` es de ThioJoe (GPL-3.0) dentro de un repo MIT.
- **winutil:** una opción descarga en ejecución una lista de bloqueo de un repo sin licencia; `react-bits` lleva Commons Clause; `config/icons` son logos ajenos.
- **privacy.sexy:** sus descripciones citan documentación de terceros.

Alcance de la revisión: archivos de licencia, búsqueda automática de cabeceras, menciones de atribución y binarios. **No** se compararon los códigos entre sí ni contra Internet: puede haber fragmentos copiados sin atribución.

## 8. Puntos que dependen de interpretación legal

1. `-only` vs `-or-later` en optimizer, privacy.sexy y Atlas.
2. Dónde termina el "hecho" y empieza el código protegido (comando de una línea).
3. Protección de la selección, categorías y presets de una fuente.
4. Derecho sui generis UE ante la extracción sistemática de colecciones enteras (privacy.sexy, ReviOS).
5. Fuerza de los términos de Hone como contrato.
6. Valor de la frase informal del README legacy de tiny11builder.
7. CC BY-SA 4.0 aplicado a software y su paso a GPLv3 y de ahí a AGPL.
8. Catálogo JSON + motor: ¿agregado u obra única?
9. `irm | iex`: ¿basta una URL a la licencia?
10. Compatibilidad de Beerware con GPL.
11. .NET autocontenido y la excepción de System Libraries de la GPL.
12. Fragmentos de SuperUser, Reddit o gists dentro de las fuentes, con régimen propio.
13. Jurisdicción aplicable (no sabemos dónde estás ni dónde se distribuirá).
14. Uso de nombres de productos y marcas en la interfaz.
