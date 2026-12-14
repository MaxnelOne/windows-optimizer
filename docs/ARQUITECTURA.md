# Arquitectura

Optimizador de Windows que reúne en un solo catálogo las opciones de 15 proyectos de
debloat/privacidad, muestra solo lo compatible con el equipo, corre sin administrador cuando puede,
y respalda y revierte cada cambio. Hay dos motores (PowerShell primero, GUI C# después) que
consumen **el mismo catálogo**.

Principios: lógico, sistemático, medible y repetible. Misma entrada (commits fijados) → misma
salida, byte a byte.

## Capas

```
 fuentes (15 repos, commits fijados)
        │  A2: extractores
        ▼
 ┌─────────────┐   contrato compartido (datos JSON, esquemas, reglas)
 │  CATÁLOGO   │   catalogo/atomos/*.json · catalogo/agrupacion/ · catalogo/datos/ · catalogo/i18n/
 └─────┬───────┘
       ▼
 ┌─────────────┐   ENTORNO: EditionID → familia, build, UBR, arquitectura del SO,
 │  ENTORNO    │   elevación, usuario destino (SID). Reglas: ADR 0005, 0006.
 └─────┬───────┘
       ▼
 ┌─────────────┐   FILTRO: requisitos + alcance + soporte del motor + detección (no_aplicable).
 │  FILTRO     │   Reglas: ADR 0006. Mismo resultado en PS y C#.
 └─────┬───────┘
       ▼
 ┌─────────────┐   MOTOR: detectar, aplicar, releer. Semántica por tipo: ADR 0004.
 │  MOTOR      │   PS: estructurados + opacos.  C#: solo estructurados.
 └─────┬───────┘
       ▼
 ┌─────────────┐   RESPALDO: registro de escritura anticipada, autocontenido, restaurable con
 │  RESPALDO   │   cualquiera de los dos motores. Formato: respaldo.schema.json, ADR 0007.
 └─────┬───────┘
       ▼
 ┌─────────────┐   INTERFAZ: temas y características (capa de agrupación), textos traducidos,
 │  INTERFAZ   │   avisos de riesgo, directiva, reinicio, compatibilidad sin verificar.
 └─────────────┘
```

## Qué es contrato compartido y qué es de cada motor

| Contrato (lo define la sesión A; PS y C# lo respetan igual) | Propio de cada motor |
|---|---|
| Esquemas `catalogo/esquema/*.schema.json` y reglas `REGLAS.md` | Lenguaje, estructura interna, módulos |
| Datos del catálogo: átomos, agrupación, ediciones, textos | Cómo se lee cada tipo de objetivo (API, cmdlet, P/Invoke) |
| Id de átomo y su normalización (ADR 0003) | Interfaz de usuario (consola PS / GUI C#) |
| Detección del entorno y tabla de ediciones (ADR 0006) | Mecanismo de relanzamiento elevado (respetando el argumento de SID) |
| Regla de filtro (ADR 0006) | Registro de diagnóstico (logs) |
| Estados de detección y semántica por tipo (ADR 0004) | Carga de la colmena de un usuario sin sesión |
| Usuario destino y resolución HKCU → HKU\<SID> (ADR 0005) | Rendimiento, paralelismo de lecturas |
| Formato y ubicación de respaldos, orden de restauración, mutex (ADR 0007) | Ejecución de opacos (solo PS) |
| Códigos de error (abajo) | Mensajes de error para humanos |
| Vectores de prueba `pruebas/vectores/` (A4) | Pruebas unitarias propias |

### Códigos de error comunes (campo `error.codigo` del respaldo)

| Código | Cuándo |
|---|---|
| `ACCESO_DENEGADO` | permisos insuficientes sobre el objetivo |
| `PROTEGIDO` | la escritura no quedó (Tamper Protection, TrustedInstaller, clave protegida) |
| `OBJETIVO_INEXISTENTE` | el objetivo desapareció entre detectar y aplicar |
| `REQUIERE_ELEVACION` | átomo de sistema en proceso sin elevar |
| `COLMENA_NO_CARGADA` | la colmena del usuario destino no está cargada y no se pudo cargar |
| `USUARIO_DESTINO_DISTINTO` | opaco de usuario con usuario destino distinto del proceso |
| `NO_SOPORTADO_EN_MOTOR` | tipo, acción o portabilidad que el motor no implementa |
| `FUENTE_NO_DISPONIBLE` | restaurar necesita una fuente (Tienda, Windows Update, medio) que no hay |
| `TIEMPO_AGOTADO` | la operación no terminó en el tiempo límite del motor |
| `ERROR_INTERNO` | cualquier otro error; el mensaje lleva el detalle |

Agregar un código es un cambio MENOR del contrato y se anota acá, junto con su texto
`error.<código en minúscula>` en `catalogo/i18n/es/error.json`.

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
- El punto de restauración del sistema (RF-11) lo crea el motor antes de la primera entrada de
  alcance sistema de una sesión; no forma parte del formato de respaldo.
- Lo único que el programa escribe fuera de su carpeta: `%ProgramData%\OptimizerRebuild\` y
  `%LOCALAPPDATA%\OptimizerRebuild\` (respaldos).

### Licencias (ADR 0010)
La procedencia de cada átomo lleva `spdx` y `clase`. En la versión 1 del contrato nada copiado
vive en `catalogo/` (solo `hecho` y `codigo_propio`), y un átomo cuya única fuente es Hone no
entra. Las reglas completas son de la sesión E: `docs/licencias/reglas-para-el-catalogo.md`.

### Hash del catálogo
`respaldo.catalogo.sha256` = SHA-256 de la forma compacta canónica (ADR 0003) de la lista de todos
los átomos ordenada por id. Lo calcula el pipeline (A2) y lo publica en un manifiesto del catálogo;
los motores lo copian, no lo recalculan.

## Estructura del repo y dueños

| Ruta | Dueño | Contenido |
|---|---|---|
| `docs/REQUISITOS.md`, `docs/PLAN.md`, `docs/BACKLOG.md` | **Orquestadora** | requisitos, plan, estado; nadie más los edita |
| `CLAUDE.md`, `.gitignore` | A | convenciones generales |
| `docs/ARQUITECTURA.md` | A | este documento |
| `docs/adr/` | A (las demás sesiones agregan ADRs propios con el número siguiente libre) | decisiones |
| `docs/licencias/` | **E** | licencias de los proyectos fuente; nadie más la toca |
| `catalogo/esquema/` | A | esquemas JSON Schema y `REGLAS.md` (generado) |
| `catalogo/datos/` | A | `ediciones.json`, `proyectos.json`; desde A2 también ajustes manuales |
| `catalogo/i18n/<idioma>/` | A (`ui.json`: B y C agregan claves `ui.*`, ver preguntas abiertas) | textos por idioma y espacio (`es` base) |
| `catalogo/atomos/` | A (generado en A2) | lotes de átomos por tipo |
| `catalogo/agrupacion/` | A (A4) | temas y características |
| `catalogo/manual/` | A (A2/A3) | átomos escritos a mano (procedencia `manual`) |
| `fuentes/` | A (A2) | `fuentes.lock.json` con URL y commit fijado de cada repo |
| `herramientas/contrato/` | A | id, forma canónica, validación |
| `herramientas/pipeline/` | A (A2) | clonado, extractores, clasificación |
| `src/powershell/` | **B** | motor PowerShell |
| `src/csharp/` | **C** | motor/GUI C# |
| `pruebas/esquema/` | A | ejemplos válidos/inválidos y validador |
| `pruebas/vectores/` | A (A4) | casos átomo + entorno + estado → acción esperada, comunes a PS y C# |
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
- [0005](adr/0005-alcance-y-usuario-destino.md) Alcance y usuario destino (HKU\<SID>)
- [0006](adr/0006-requisitos-evidencia-y-efectos.md) Requisitos con evidencia, filtro y efectos
- [0007](adr/0007-reversion-respaldo-y-opacos.md) Reversión, respaldo compartido y opacos
- [0008](adr/0008-versionado-del-contrato.md) Versionado semántico de los esquemas
- [0009](adr/0009-textos-e-idiomas.md) Textos e idiomas: claves derivadas, espacios, plurales
- [0010](adr/0010-licencias-en-la-procedencia.md) Licencias en la procedencia

## Fases de la sesión A
- **A1 contrato** (hecha): esquemas, ejemplos, validador, ADRs.
- **A2 pipeline reproducible**, por rebanadas (PLAN.md): `fuentes/fuentes.lock.json`, clonado
  exacto, y extractores **por fuente** que emiten átomos de cualquier tipo, con un filtro de salida
  `--fuente <id>... --tipo <tipo>...` (la primera rebanada, T-006, es `--tipo registro` con colmena
  HKCU de 2–3 fuentes). Los lotes por tipo (`catalogo/atomos/<tipo>.json`) y la deduplicación entre
  fuentes por id hacen que sumar una fuente o un tipo no cambie los átomos ya extraídos. Métricas:
  cobertura por fuente, hash estable entre corridas, diff entre locks.
- **A3 clasificación**: alcance por reglas, requisitos desde ADMX → CSP → código → manual, métricas
  por nivel de evidencia.
- **A4 agrupación y vectores**: temas/características y `pruebas/vectores/`.
