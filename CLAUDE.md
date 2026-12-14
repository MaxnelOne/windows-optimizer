# Optimizer-Rebuild: convenciones para todas las sesiones

Optimizador de Windows con un catálogo único (15 proyectos fuente) y dos motores (PowerShell, C#)
que lo consumen. Leé `docs/ARQUITECTURA.md` antes de tocar nada: ahí están las capas, qué es
contrato compartido y qué carpeta es de qué sesión.

## Dueños de carpetas
- A (contrato y catálogo): `catalogo/`, `fuentes/`, `herramientas/`, `pruebas/esquema/`,
  `pruebas/vectores/`, `docs/ARQUITECTURA.md`, `docs/adr/`, este archivo.
- B (motor PowerShell): `motores/powershell/`, `pruebas/motor-ps/`.
- C (motor C#): `motores/csharp/`, `pruebas/motor-cs/`.
- D (laboratorio/QA por edición): `laboratorio/`.
- E (licencias): `docs/licencias/`. **Nadie más escribe ahí.**
- F (release/CI): `.github/`, `release/`.
Si necesitás un cambio en una carpeta ajena, dejalo escrito (issue, nota o ADR propuesto); no lo
edites.

## Git
- Commiteá solo tus rutas con `git add <rutas>` explícitas. **Nunca `git add .` ni `git add -A`.**
- No reescribas historia ajena (nada de reset, rebase de lo publicado, stash de cambios ajenos).
- Mensajes de commit en castellano, en imperativo.

## Repos fuente
- Los clones van en `C:\optsrc\<proyecto>` (ruta corta, fuera de OneDrive). Nunca se commitean.
- No se modifica nada en `D:\Users\noteb\windows-optimizer` (intento anterior, solo lectura y no
  confiable como dato).

## Contrato de datos
- El contrato son los esquemas de `catalogo/esquema/` + `REGLAS.md` + los ADR 0001–0010. Los dos
  motores lo implementan igual; si un motor necesita algo que el contrato no dice, se pide a la
  sesión A, no se inventa.
- Validar todo: `python -I pruebas/esquema/correr.py` (requiere
  `python -m pip install -r herramientas/requirements.txt`). Tiene que terminar en `RESULTADO: OK`.
- JSON UTF-8 sin BOM, LF, solo enteros. Archivos del catálogo en forma canónica
  (`python -I herramientas/contrato/formatear.py <archivos>`).

## Decisiones
Toda decisión de diseño va en un ADR: `docs/adr/NNNN-titulo.md` con Contexto, Decisión,
Alternativas y Consecuencias. Numeración global: tomá el siguiente número libre.

## Principios
Lógico, sistemático, medible, repetible. Misma entrada → misma salida byte a byte. Cada fase se
cierra con métricas en números.
