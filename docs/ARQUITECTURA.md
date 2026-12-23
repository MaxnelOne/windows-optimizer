# Arquitectura

Optimizador de Windows que reúne en un solo catálogo las opciones de 14 proyectos de
debloat/privacidad, muestra solo lo compatible con el equipo, y respalda y revierte cada cambio. Pide
administrador al abrir y no tiene otro modo (P-13). Hay dos motores (PowerShell primero, GUI C# después)
que consumen **el mismo catálogo**.

Principios: lógico, sistemático, medible y repetible. Misma entrada (commits fijados) → misma
salida, byte a byte.

## Capas

```
 fuentes (14 repos, commits fijados)
        │  A2: extractores
        ▼
 ┌─────────────┐   contrato compartido (datos JSON, esquemas, reglas)
 │  CATÁLOGO   │   manifiesto.json → atomos/ · agrupacion/ · datos/ · i18n/. ADR 0012.
 └─────┬───────┘
       ▼
 ┌─────────────┐   ENTORNO: EditionID → familia, build, UBR, arquitectura del SO,
 │  ENTORNO    │   dominio y MDM, usuario destino (SID). Reglas: ADR 0005, 0006.
 └─────┬───────┘
       ▼
 ┌─────────────┐   FILTRO: qué se muestra y, si no, el primer motivo. Reglas: ADR 0006.
 │  FILTRO     │   Mismo resultado en PS y C#.
 └─────┬───────┘
       ▼
 ┌─────────────┐   PLAN: dependencias, conflictos y orden. Reglas: ADR 0011.
 │  PLAN       │
 └─────┬───────┘
       ▼
 ┌─────────────┐   MOTOR: capturar todo, aplicar, releer. Semántica por tipo: ADR 0004.
 │  MOTOR      │   Opacos: PS los ejecuta; C# llama a PowerShell.
 └─────┬───────┘
       ▼
 ┌─────────────┐   RESPALDO: completo antes de tocar nada, autocontenido, restaurable con
 │  RESPALDO   │   cualquiera de los dos motores. Formato: respaldo.schema.json, ADR 0007.
 └─────┬───────┘
       ▼
 ┌─────────────┐   INTERFAZ: temas y características (capa de agrupación), textos traducidos,
 │  INTERFAZ   │   avisos de riesgo, directiva, reinicio, compatibilidad sin verificar,
 └─────────────┘   aviso resaltado de lo que no se deshace o borra datos (P-46: nada se oculta).
```

## Qué es contrato compartido y qué es de cada motor

| Contrato (lo define la sesión A; PS y C# lo respetan igual) | Propio de cada motor |
|---|---|
| Esquemas `catalogo/esquema/*.schema.json` y reglas `REGLAS.md` | Lenguaje, estructura interna, módulos |
| Datos del catálogo: átomos, agrupación, ediciones, textos | Cómo se lee cada tipo de objetivo (API, cmdlet, P/Invoke) |
| Id de átomo y su normalización (ADR 0003) | Interfaz de usuario (consola PS / GUI C#) |
| Detección del entorno y tabla de ediciones (ADR 0006) | Cómo se eleva al abrir (pasando el SID de quien lo abrió) |
| Filtro, motivos y su orden (ADR 0006); plan de aplicación y reversión (ADR 0011) | Registro de diagnóstico (logs) |
| Estados de detección, semántica por tipo y bytes de cada valor (ADR 0004) | Cómo se llama a las funciones de Windows |
| Usuario destino y resolución HKCU → HKU\<SID> (ADR 0005) | Rendimiento, paralelismo de lecturas |
| Formato, ubicación y permisos de respaldos, mutex (ADR 0007) | Cómo se lanza el proceso de los opacos |
| Qué hacer con lo que no se conoce (ADR 0008) | Aviso al usuario |
| Códigos de error (abajo) | Mensajes de error para humanos |
| Vectores de prueba `pruebas/vectores/` | Pruebas unitarias propias |

### Códigos de error comunes (campo `error.codigo` del respaldo)
Lista cerrada en `comun.schema.json` (R-ERR-CODIGO); cada uno tiene su texto
`error.<código en minúscula>` en `catalogo/i18n/es/error.json`. Agregar uno es un cambio MENOR.

| Código | Cuándo |
|---|---|
| `ACCESO_DENEGADO` | permisos insuficientes sobre el objetivo, aun como administrador, también al releer después de escribir |
| `CAPTURA_IMPOSIBLE` | no se pudo leer el estado previo; no se aplicó (ADR 0007) |
| `COLMENA_NO_CARGADA` | la colmena del usuario destino no está cargada; en 1.0.0 no se carga (ADR 0005) |
| `DEPENDENCIA_FALLIDA` | falló o se omitió un átomo del que depende (ADR 0011) |
| `ERROR_INTERNO` | cualquier otro error; el mensaje lleva el detalle |
| `FUENTE_NO_DISPONIBLE` | restaurar necesita una fuente (Tienda, Windows Update, medio) que no hay |
| `MODIFICADO_DESPUES` | al revertir, alguien lo había cambiado y no se confirmó pisarlo (ADR 0011) |
| `NO_SOPORTADO_EN_MOTOR` | el motor no conoce algo del átomo o de la entrada (ADR 0008) |
| `OBJETIVO_INEXISTENTE` | el objetivo desapareció entre detectar y aplicar, o ya no está al revertir (ADR 0019) |
| `PROTEGIDO` | la escritura no quedó (Tamper Protection, TrustedInstaller, clave protegida) |
| `REINICIO_PENDIENTE` | al aplicar o al revertir, Windows no deja volver a encender una característica opcional hasta reiniciar (DISM da `0x80070032`). El intento queda `omitido` y la entrada sigue para revertir después de reiniciar (ADR 0021, contrato 1.3.0). Al aplicar, la entrada queda `omitido` (ADR 0022, contrato 1.4.0) |
| `RESPALDO_NO_DISPONIBLE` | el respaldo no se puede guardar o leer: no se aplica ni se revierte nada hasta resolverlo (ADR 0007). Al empezar solo se avisa; en una entrada, el plan se frenó antes de llegar a ella |
| `MODIFICADO_ANTES` | el objetivo cambió por fuera entre la captura y la escritura: no se tocó (ADR 0007) |
| `CANCELADO` | la persona canceló antes de llegar a ese átomo |
| `SESION_INTERRUMPIDA` | hubo un corte antes de confirmar el cambio (ADR 0011) |
| `TIEMPO_AGOTADO` | la operación no terminó en el tiempo límite |
| `USUARIO_DESTINO_DESCONOCIDO` | no se sabe qué usuario abrió el programa (ADR 0005) |
| `USUARIO_DESTINO_DISTINTO` | opaco de usuario, y el usuario destino no es la cuenta del proceso |

Otras dos situaciones impiden empezar, no pertenecen a ninguna entrada y cada motor las informa con un
texto `ui.*`: la raíz de respaldos no es segura (`ui.bloqueo.carpeta`, ADR 0007) y hay otra sesión abierta
(`ui.bloqueo.otra_sesion`, o `ui.bloqueo.mutex` si da acceso denegado). Si falta espacio, `ui.bloqueo.espacio`.

### Trampas de JSON y de registro para los motores

| Tema | PowerShell 5.1 | C# (`System.Text.Json`) |
|---|---|---|
| Profundidad | `ConvertTo-Json -Depth 100` siempre: por defecto corta en 2 sin avisar | subir `MaxDepth` (64 por defecto) a 256 al leer y al escribir |
| UTF-8 sin BOM | `[IO.File]::WriteAllText` con `UTF8Encoding($false)`; `Set-Content -Encoding UTF8` agrega BOM | `File.WriteAllBytes` o `UTF8Encoding(false)` |
| Leer el archivo | `[IO.File]::ReadAllText`; `Get-Content` sin `-Encoding` usa ANSI | por defecto es UTF-8 |
| Nulos | no escribir la propiedad | `DefaultIgnoreCondition = WhenWritingNull` |
| Arreglo de un elemento | envolver con `@()`, también al devolverlo de una función | — |
| Claves desconocidas | quedan en el objeto: revisarlas (ADR 0008) | se descartan solas: usar `[JsonExtensionData]` en los campos críticos |
| Enums | cadenas | leer como cadena y comprobar; el conversor lanza una excepción |
| Fechas | 7.x convierte las cadenas ISO en `DateTime`: usar `-DateKind String` (7.5 o posterior); 5.1 las deja como cadena | leer como cadena |
| Valores de registro | leer y escribir en crudo (ADR 0004): `RegQueryValueExW` y `RegSetValueExW` con `Add-Type`, en C# 5. En modo de lenguaje restringido `Add-Type` falla: comprobarlo al abrir y avisar. Al escribir, memoria propia con dos bytes `ff` al final; al borrar claves, `NtDeleteKey` sin seguir enlaces | las mismas funciones con `DllImport` y los mismos cuidados; `RegistryKey.GetValue` da `null` en los tipos raros |
| Bytes a texto | `New-Object Text.UnicodeEncoding($false, $false, $true)`: falla con UTF-16 inválido. `-eq` compara según el idioma e ignora U+0000: comparar los bytes, o con `[string]::Equals(a, b, 'Ordinal')` | igual; `Encoding.Unicode` lo reemplaza sin avisar |

Después de escribir un respaldo se relee y se compara antes de tocar el sistema.

### Textos e idiomas (RF-08, ADR 0009)
`catalogo/i18n/<idioma>/<espacio>.json`, espacios `catalogo` (atomo.*, tema.*, caracteristica.*),
`ui` (ui.*) y `error` (error.*). Solo existe `es`. Cadena de respaldo de los motores: idioma de la
interfaz del sistema → `es`; una clave que falta en `es` es error de validación, nunca un texto
vacío.

### Auditoría, punto de restauración y rutas (RF-11, RF-12, RNF-06)
- Los respaldos son también el registro de auditoría: cada entrada dice qué átomo, cuándo, con qué
  proceso y usuario destino y con qué resultado; las restauraciones se anotan en la misma entrada.
  Si hace falta un registro aparte (p. ej. sesiones que no aplicaron nada), se define en un ADR
  nuevo con su esquema.
- El punto de restauración del sistema (RF-11) lo crea el motor entre la confirmación del plan y la
  primera escritura. Qué hacer si está desactivado o falla, y dónde se registra, se define en T-011.
- Lo único que el programa escribe fuera de su carpeta: `%ProgramData%\OptimizerRebuild\` (respaldos).

### Licencias (ADR 0010)
Código GPL-3.0-or-later; datos y textos del catálogo CC0-1.0 (`catalogo/LICENCIA.md`). Nada se copia de
una fuente, solo hechos. Son fuentes admitidas las que `docs/licencias/fuentes.json` marca `solo_hechos`:
hoy 14. HoneCtrl está excluido y el validador lo rechaza también como fuente secundaria. La
documentación de Microsoft es la fuente preferida (RF-14). Las reglas completas son de la sesión E:
`docs/licencias/reglas-para-el-catalogo.md`.

### Manifiesto y hash del catálogo (ADR 0012)
`catalogo/manifiesto.json` lista los archivos con su SHA-256 y da el hash total, que los motores copian a
`respaldo.catalogo.sha256`. Quien cambie un archivo listado (también `ui.json`) lo regenera con
`python -I herramientas/contrato/manifiesto.py`.

## Estructura del repo y dueños

| Ruta | Dueño | Contenido |
|---|---|---|
| `docs/REQUISITOS.md`, `docs/PLAN.md`, `docs/BACKLOG.md` | **Orquestadora** | requisitos, plan, estado; nadie más los edita |
| `CLAUDE.md`, `.gitignore`, `.gitattributes` | A | convenciones generales |
| `docs/ARQUITECTURA.md` | A | este documento |
| `docs/adr/` | A (las demás sesiones agregan ADRs propios con el número siguiente libre) | decisiones |
| `docs/licencias/` | **E** | licencias de los proyectos fuente; nadie más la toca |
| `catalogo/esquema/` | A | esquemas JSON Schema y `REGLAS.md` (generado) |
| `catalogo/manifiesto.json` | A (generado; lo regenera quien cambie un archivo listado) | índice y hash del catálogo |
| `catalogo/LICENCIA.md`, `catalogo/LICENSES/` | A | alcance y texto de CC0-1.0 |
| `catalogo/datos/` | A | `ediciones.json`, `proyectos.json`; desde A2 también ajustes manuales |
| `catalogo/i18n/<idioma>/` | A (`ui.json`: B y C agregan claves `ui.*`, ver preguntas abiertas) | textos por idioma y espacio (`es` base) |
| `catalogo/atomos/` | A (generado en A2) | lotes de átomos por tipo |
| `catalogo/agrupacion/` | A (A4) | temas y características |
| `catalogo/manual/` | A (A2/A3) | átomos escritos a mano (procedencia `manual`) |
| `fuentes/` | A (A2) | `fuentes.lock.json` con URL y commit fijado de cada repo |
| `herramientas/contrato/` | A | id, forma canónica, validación, manifiesto, implementación de referencia |
| `herramientas/pipeline/` | A (A2) | clonado, extractores, clasificación |
| `src/powershell/` | **B** | motor PowerShell |
| `src/csharp/` | **C** | motor/GUI C# |
| `pruebas/esquema/` | A | ejemplos válidos/inválidos y validador |
| `pruebas/vectores/` | A | `contrato/`: comportamiento del contrato; `catalogo/`: átomos reales, generados con `vectores_catalogo.py`. Comunes a PS y C# |
| `pruebas/pester/` | B | pruebas propias del motor PS |
| `pruebas/laboratorio/` | **D** | máquinas/sandbox por edición, resultados de verificación |
| `docs/revisiones/` | **R** | informes de revisión (R solo lee el resto) |
| `.github/`, `build/` | **F** | CI y empaquetado |

Fuera del repo: los clones de los repos fuente van en `C:\optsrc\` (ruta corta, fuera de OneDrive,
nunca se commitean).

## Decisiones (ADR)
- [0001](adr/0001-formato-json-y-validacion.md) Formato JSON + JSON Schema 2020-12, validado con Python
- [0002](adr/0002-modelo-de-atomo.md) Modelo: átomos, lotes y agrupación separados
- [0003](adr/0003-identidad-del-atomo.md) Id determinista del átomo
- [0004](adr/0004-semantica-por-tipo.md) Semántica por tipo: detección, captura, restauración
- [0005](adr/0005-alcance-y-usuario-destino.md) Alcance, usuario destino y elevación (HKU\<SID>)
- [0006](adr/0006-requisitos-evidencia-y-efectos.md) Requisitos con evidencia, filtro y efectos
- [0007](adr/0007-reversion-respaldo-y-opacos.md) Reversión, respaldo compartido y opacos
- [0008](adr/0008-versionado-del-contrato.md) Versionado, partes provisionales y compatibilidad
- [0009](adr/0009-textos-e-idiomas.md) Textos e idiomas: claves derivadas, espacios, plurales
- [0010](adr/0010-licencias-en-la-procedencia.md) Licencias y fuentes en la procedencia
- [0011](adr/0011-plan-de-aplicacion-y-reversion.md) Plan de aplicación y de reversión
- [0012](adr/0012-manifiesto-del-catalogo.md) Manifiesto del catálogo
- [0013](adr/0013-cierre-de-la-revision-del-contrato.md) Cierre de la revisión: destino de H-01 a H-28, S-01 a S-07 y N-01 a N-06
- [0014](adr/0014-aclaraciones-al-contrato-1.0.0.md) Aclaraciones al contrato 1.0.0
- [0015](adr/0015-resultados-de-los-ensayos-de-escritura.md) Resultados de los ensayos de escritura
- [0016](adr/0016-lectura-independiente-del-registro.md) Lectura independiente del registro
- [0017](adr/0017-arbol-de-grupos.md) Árbol de grupos, opciones y conjuntos
- [0018](adr/0018-orden-de-las-opciones.md) Orden de las opciones en pantalla (contrato 1.1.0)
- [0019](adr/0019-servicios-y-tareas.md) Servicios y tareas programadas (contrato 1.2.0)
- [0021](adr/0021-aplicaciones-caracteristicas-capacidades-y-comandos.md) Aplicaciones, características, capacidades y comandos (contrato 1.3.0)
- [0022](adr/0022-lo-que-no-vuelve-y-correcciones-de-la-0-4.md) Lo que no vuelve al revertir, y correcciones de la 0.4 (contrato 1.4.0)
- [0024](adr/0024-activar-y-desactivar.md) Activar, Desactivar y desplegables de valores (contrato 1.5.0, versión 0.5.0)

## Fases de la sesión A
- **A1 contrato** (hecha): esquemas, ejemplos, validador, ADRs. Versión 1.0.0 congelada; va por la 1.5.0
  (núcleo, `registro`, `servicio`, `tarea_programada`, `appx`, `caracteristica_opcional`, `capacidad` y `comando`); los otros 7
  tipos y las acciones que eliminan, detienen o arrancan, provisionales (ADR 0008, 0019 y 0021).
- **A2 pipeline reproducible**, por rebanadas (PLAN.md): `fuentes/fuentes.lock.json`, clonado
  exacto, y extractores **por fuente** que emiten átomos de cualquier tipo, con un filtro de salida
  `--fuente <id>... --tipo <tipo>...` (la primera rebanada, T-006, es `--tipo registro` con colmena
  HKCU de 2–3 fuentes). Los lotes por tipo (`catalogo/atomos/<tipo>.json`) y la deduplicación entre
  fuentes por id hacen que sumar una fuente o un tipo no cambie los átomos ya extraídos. Métricas:
  cobertura por fuente, hash estable entre corridas, diff entre locks.
- **A3 clasificación**: alcance por reglas, requisitos desde ADMX → CSP → código → manual, métricas
  por nivel de evidencia.
- **A4 agrupación y vectores**: temas/características y `pruebas/vectores/`.
