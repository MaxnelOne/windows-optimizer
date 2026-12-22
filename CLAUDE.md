# Optimizer-Rebuild: convenciones para todas las sesiones

Optimizador de Windows con un catálogo único (14 proyectos fuente) y dos motores (PowerShell, C#)
que lo consumen. Leé `docs/ARQUITECTURA.md` antes de tocar nada: ahí están las capas, qué es
contrato compartido y qué carpeta es de qué sesión.

## Dueños de carpetas
La tabla oficial está en `docs/PLAN.md` (de la orquestadora); resumen:
- Orquestadora: `docs/REQUISITOS.md`, `docs/PLAN.md`, `docs/BACKLOG.md`.
- A (contrato y catálogo): `catalogo/`, `fuentes/`, `herramientas/`, `pruebas/esquema/`,
  `pruebas/vectores/`, `docs/ARQUITECTURA.md`, `docs/adr/`, este archivo.
- B (motor PowerShell): `src/powershell/`, `pruebas/pester/`.
- C (motor C#): `src/csharp/`.
- D (laboratorio/QA): `pruebas/laboratorio/`.
- E (licencias): `docs/licencias/`. **Nadie más escribe ahí.**
- F (release/CI): `.github/`, `build/`.
- R (revisión): `docs/revisiones/`; el resto solo lo lee.
Si necesitás un cambio en una carpeta ajena, dejalo escrito (issue, nota o ADR propuesto); no lo
edites.

## Git
- Commiteá solo tus rutas con `git add <rutas>` explícitas. **Nunca `git add .` ni `git add -A`.**
- No reescribas historia ajena (nada de reset, rebase de lo publicado, stash de cambios ajenos).
- Cada tarea del BACKLOG va en su rama y worktree `tarea/T-NNN-descripcion`; a `main` integra la
  orquestadora después de la revisión y el OK del usuario.
- Mensajes de commit en castellano, en imperativo.

## Repos fuente
- Los clones van en `C:\optsrc\<proyecto>` (ruta corta, fuera de OneDrive). Nunca se commitean.
- No se modifica nada en `D:\Users\noteb\windows-optimizer` (intento anterior, solo lectura y no
  confiable como dato).

## Contrato de datos
- El contrato son los esquemas de `catalogo/esquema/` + `REGLAS.md` + los ADR 0001–0022 (sin el 0020). Los dos
  motores lo implementan igual; si un motor necesita algo que el contrato no dice, se pide a la
  sesión A, no se inventa.
- Validar todo: `python -I pruebas/esquema/correr.py` (requiere
  `python -m pip install -r herramientas/requirements.txt`). Tiene que terminar en `RESULTADO: OK`.
- JSON UTF-8 sin BOM, LF, solo enteros. Archivos del catálogo en forma canónica
  (`python -I herramientas/contrato/formatear.py <archivos>`).

- El núcleo y `registro`, `servicio`, `tarea_programada`, `appx`, `caracteristica_opcional`, `capacidad` y `comando`
  están congelados (contrato 1.4.0, que entra con la 0.4). Los otros 7 tipos y las acciones que eliminan, detienen o
  arrancan son **provisionales**: pueden cambiar hasta su rebanada y no se publican (ADR 0008).
- Si cambiás un archivo de `catalogo/` que lista el manifiesto (también `ui.json`), regeneralo:
  `python -I herramientas/contrato/manifiesto.py` (ADR 0012).
- Los motores se prueban con `pruebas/vectores/contrato/` (formato en su README).

## Decisiones que afectan a todos
- El programa **pide administrador al abrir**; no hay otro modo (P-13). El lanzador guarda el SID de quien
  lo abrió antes de elevar, y los cambios de usuario se escriben siempre en `HKU\<SID>`, nunca en la HKCU
  del proceso (ADR 0005).
- `alcance` dice a quién afecta un cambio; no decide permisos ni qué se muestra (D-07).
- Los respaldos viven solo en `%ProgramData%\OptimizerRebuild\respaldos\`. Primero se respalda todo el plan y
  después se cambia; si el respaldo falla, no se cambia nada (ADR 0007 y 0011).
- Código GPL-3.0-or-later; datos del catálogo CC0-1.0. **No se copia código ni texto de ninguna fuente**,
  solo hechos. La documentación de Microsoft es la fuente preferida (ADR 0010).
- HoneCtrl está **excluido**: no es fuente ni pista. Solo valen las fuentes `solo_hechos` de
  `docs/licencias/fuentes.json`.
- Nada se oculta por irreversible: lo irreversible, y lo que borra datos o deja un efecto que no vuelve
  (`reversion.no_vuelve`), va a la vista con un aviso muy resaltado (P-46, ADR 0022, que entra con la 0.4). Un
  `comando` que guarda el valor inicial y puede reponerlo es reversible; si no puede, es irreversible (P-18, ADR 0006).

## Decisiones
Toda decisión de diseño va en un ADR: `docs/adr/NNNN-titulo.md` con Contexto, Decisión,
Alternativas y Consecuencias. Numeración global: tomá el siguiente número libre.

## Principios
Lógico, sistemático, medible, repetible. Misma entrada → misma salida byte a byte. Cada fase se
cierra con métricas en números.
