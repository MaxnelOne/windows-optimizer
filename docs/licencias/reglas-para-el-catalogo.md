# Reglas para el catálogo (sesión A)

No es asesoramiento legal. Fundamento en [`analisis.md`](analisis.md); datos legibles por máquina en [`fuentes.json`](fuentes.json).

Las reglas suponen la opción por defecto mientras el usuario no decida la licencia: **la más restrictiva para copiar (como si el proyecto fuera MIT)**. Así cualquier decisión posterior es posible sin reescribir el catálogo.

## Obligatorias

**R1. Guardar datos, no texto de la fuente.** Cada opción se representa con campos estructurados (colmena, clave, nombre, tipo, valor, valor original; servicio y tipo de inicio; ruta de tarea; nombre de paquete). El motor genera el comando desde esos campos.

**R2. Nombres y descripciones propios.** No copiar, traducir ni parafrasear de cerca `Content`, `Description`, `docs`, advertencias ni comentarios de ninguna fuente, tampoco de las MIT. Redactar a partir de los datos (qué cambia y qué efecto tiene), idealmente citando documentación de Microsoft como enlace, sin copiarla.

**R3. Taxonomía propia.** No replicar categorías, orden, presets ni niveles "recomendado/riesgo" de una fuente como si fueran nuestros. Se puede registrar como evidencia que "la fuente F incluye la opción en su preset P" (un hecho, con enlace). No importar presets completos.

**R4. Procedencia obligatoria en cada átomo**, una entrada por fuente que lo respalda:

| Campo | Contenido |
|---|---|
| `fuente_id` | `id` de `fuentes.json` |
| `commit` | SHA de 40 caracteres |
| `ruta` | ruta dentro del repo |
| `lineas` | `inicio-fin` |
| `url` | `https://github.com/{repo}/blob/{sha}/{ruta}#L..-L..` |
| `spdx` | licencia **efectiva** de esa ruta (aplicar `excepciones`) |
| `clase` | `hecho` \| `codigo_propio` \| `codigo_copiado` \| `texto_copiado` |
| `extraido_el` | fecha ISO |

Para `codigo_copiado` / `texto_copiado`, además: `titular`, `modificado` (sí/no), `fecha_modificacion`.

**R5. Mismo commit que la auditoría.** Extraer en los SHA de `fuentes.json`. Si se usa otro, volver a leer el archivo de licencia en ese SHA y actualizar `fuentes.json` (pedírselo a la sesión E). En ReviOS está **prohibido** ir antes del commit `637a016ffc` (era NC). En tiny11builder, anotar también la rama.

**R6. Átomos `codigo` / `comando`:**

| Situación | Acción |
|---|---|
| Invocación única de una herramienta estándar de Windows cuyos argumentos son datos (`sc.exe config X start= disabled`, `schtasks /Change ... /Disable`) | Guardar como datos; lo genera el motor. `clase: hecho` |
| Lógica propia (condiciones, bucles, varias sentencias, P/Invoke, manejo de errores) con fuente **MIT o Beerware** | Preferir reescribir. Si se copia: `codigo_copiado`, archivo separado por licencia, aviso en NOTICE |
| Ídem con fuente **GPL, AGPL o CC-BY-SA** | **No copiar** hasta que el usuario elija licencia. Marcar `pendiente_licencia: true` y guardar solo la URL |
| Ídem con fuente **Hone o tiny11builder** | **No copiar nunca.** Reescribir desde la documentación del sistema |

Si se elige GPL-3.0, la tercera fila pasa a permitida: `codigo_copiado` en `codigo/GPL-3.0/`, `codigo/AGPL-3.0/`, etc.

Reescribir significa escribir desde la descripción funcional (qué estado dejar), no renombrar variables del original.

**R7. Separación por licencia.** Nada copiado vive dentro de los JSON de hechos. Estructura:

```
catalogo/            # solo hechos y texto propio
codigo/<SPDX>/       # fragmentos copiados, cada uno con cabecera: fuente, SHA, titular, licencia, cambios
```

**R8. Hone: excluido por defecto.** Se puede anotar la URL como pista, pero una opción no entra al catálogo si su **única** evidencia es Hone. Nunca copiar sus `.cfg`, `.ini`, `.usf`, `.veg` ni binarios.

**R9. tiny11builder: solo hechos.**

**R10. No copiar binarios, fuentes tipográficas, iconos, logos, fondos ni listas de terceros** (todo lo que `excepciones` marca `prohibido`, y en general cualquier `.exe/.dll/.cab/.zip/.bin/.ttf`). Para descargas en ejecución, guardar URL y hash, no el contenido. No importar `winapp2.ini` ni la lista de Ruddernation-Designs.

**R11. Atlas:** solo `package/Executables`. Sus archivos son GPL-3.0; los binarios de `AtlasModules/Tools` y `Packages` no se redistribuyen.

**R12. xd-AntiSpy:** tratar `plugins/Super_God_Mode.ps1` como GPL-3.0. En general, si un archivo nombra otro autor o licencia en su cabecera, manda la cabecera: actualizar `excepciones`.

## Validaciones automáticas (para que sea medible)

El build del catálogo debe fallar si:

1. un átomo no tiene procedencia completa (R4);
2. `commit` no coincide con el de `fuentes.json` para esa fuente;
3. `spdx` no coincide con el efectivo de la ruta;
4. hay `codigo_copiado` o `texto_copiado` con una fuente cuyo `uso.codigo_y_texto` no está permitido para la licencia configurada del proyecto;
5. hay contenido copiado dentro de `catalogo/`;
6. una descripción propia comparte **8 o más palabras consecutivas** con un texto de la fuente (umbral convencional nuestro, no legal; cubre copias, no traducciones);
7. un artefacto generado (script, `.exe`, release) no incluye los avisos de `NOTICE.md`.

## Informe por extracción

Contar por fuente: átomos totales, por `clase`, con `pendiente_licencia`, y rechazados.
