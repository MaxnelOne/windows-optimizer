# Plan de trabajo

> Dueño de este archivo: **sesión orquestadora**. Las demás sesiones lo leen y no lo editan.

## Cómo se organiza el trabajo

El proyecto se reparte entre sesiones especializadas, como un equipo. Se comunican **solo a través del repo**: lo que no está escrito en un archivo, para las demás sesiones no existe.

| Sesión | Rol en un equipo | Es dueña de |
|---|---|---|
| Orquestadora | Líder técnico | `docs/REQUISITOS.md`, `docs/PLAN.md`, `docs/BACKLOG.md` |
| A · Contrato y catálogo | Equipo de datos | `catalogo/`, `fuentes/`, `herramientas/`, `pruebas/esquema/`, `pruebas/vectores/`, `docs/ARQUITECTURA.md`, `docs/adr/` |
| B · Motor PowerShell | Equipo de producto | `src/powershell/`, `pruebas/pester/` |
| C · Motor C# | Equipo de producto | `src/csharp/` |
| D · Laboratorio y QA | QA | `pruebas/laboratorio/` |
| E · Licencias | Legal / compliance | `docs/licencias/` |
| F · Release y CI | DevOps | `.github/`, `build/` |
| R · Revisor | Revisión entre pares | nada: solo lectura; escribe su informe en `docs/revisiones/` |

Una sesión nunca escribe fuera de sus carpetas. Si necesita un cambio en una carpeta ajena, lo pide en su reporte.

## Las 6 reglas

1. **Rebanadas verticales antes que fases horizontales.** No se cataloga todo antes de tener un motor. Cada rebanada lleva un tipo de cambio de punta a punta: catálogo → motor → respaldo → prueba en VM. Así un error de diseño del contrato aparece con 10 átomos, no con 9.000.
2. **Los consumidores revisan el contrato antes de congelarlo.** Ninguna versión del esquema pasa a "congelada" sin que la revise alguien que lo va a usar desde PowerShell 5.1 y desde C# (`System.Text.Json`).
3. **Nadie aprueba su propio trabajo.** Cada entrega la revisa otra sesión (R, en solo lectura) contra su criterio de terminado. La orquestadora verifica las métricas. El usuario aprueba la integración.
4. **El estado vive en `docs/BACKLOG.md`,** no en las conversaciones. Cada tarea tiene id, dueño, dependencias, estado y criterio de terminado medible.
5. **Tareas cortas.** Una tarea entra en una sesión de trabajo y se puede entregar sola. Si no entra, se parte.
6. **Lo que escribe en el sistema se prueba solo en máquinas virtuales.** En la PC del usuario las sesiones solo pueden leer el estado y correr pruebas que no modifican Windows (validadores, vectores con estado simulado). Toda prueba que escriba en el registro, servicios, tareas, apps o archivos del sistema, o que pida elevación, corre en una VM descartable (Windows Sandbox o Hyper-V). Los scripts de esas pruebas comprueban que están en la VM del laboratorio y, si no, se niegan a correr.

## Git

- Rama principal: `main`. Solo se integra trabajo revisado y aprobado por el usuario.
- Desde el primer commit de `main`, cada tarea que escribe código se hace en **su propia rama y su propio worktree** (`tarea/T-NNN-descripcion`). Las sesiones no comparten la carpeta.
- Commits con rutas explícitas; nunca `git add .`.
- La integración la hace la orquestadora después de la revisión de R y el OK del usuario.

## Etapas

### Etapa 0 · Fundaciones
Contrato v1 en borrador (A1) y auditoría de licencias (E), en paralelo. Revisión del contrato por consumidores (R). Ajustes y congelado del contrato v1.0.0.

### Etapa 1 · Rebanada vertical 1: registro HKCU
El caso más simple que recorre todo el sistema. Incluye desde el inicio el pedido de administrador y la aplicación sobre `HKU\<SID>` del usuario que abrió el programa (RF-04, RF-05).
- A: lock de fuentes y extracción **solo** de átomos de registro HKCU de 2–3 fuentes (~10–30 átomos), con textos en `es`.
- A: casos de prueba compartidos (vectores) para esos átomos.
- B: motor PS mínimo: entorno, filtro, leer estado, aplicar, respaldo, revertir, textos por clave, interfaz mínima.
- D: laboratorio mínimo y prueba de punta a punta en una VM.
- R: revisión cruzada de todo lo anterior.

**Salida medible:** 100% de vectores en verde en PS 5.1 y 7; ida y vuelta aplicar → revertir deja el registro idéntico (diff vacío); 0 literales en la interfaz.

### Etapa 2 · Rebanada vertical 2: registro HKLM y directivas
Ejercita los cambios de todo el sistema, las claves de directiva y la elevación con otra cuenta (RF-05).

### Etapa 2b · Primera versión utilizable (0.1), solo PowerShell
Apenas cierra la etapa 2 se publica para uso propio una versión con lo que ya está probado: ajustes de registro, con respaldo y reversión.
- A: extracción de átomos de registro de las 14 fuentes, agrupados en temas.
- B: interfaz de consola completa para ese catálogo y el lanzador.
- D: prueba de punta a punta en la VM con el catálogo completo de registro.
- F: armado del paquete portable.

Los demás tipos se agregan después, en versiones 0.x.

### Etapa 3 · Rebanadas por tipo
Servicios, tareas programadas, appx, características y capacidades, archivos, hosts y firewall, y comandos opacos. Una rebanada por tipo, con el mismo patrón.

### Etapa 4 · Clasificación y escala
Requisitos de edición y build con evidencia (ADMX → Policy CSP → código de los proyectos → manual), y extracción de las 14 fuentes para los tipos que falten.

### Etapa 5 · Producto PowerShell 1.0
Release, CI e idiomas adicionales.

### Etapa 6 · Versión C# (pospuesta, P-19)
Motor y GUI en C#. No empieza hasta que la versión PowerShell esté en uso. R ya comprobó que el contrato se lee y se ejecuta igual desde C# (`docs/revisiones/T-004.md`), así que posponerla no obliga a rehacer nada. Incluye la firma del ejecutable.

## Formato de reporte de cada sesión

Al terminar una tarea, toda sesión reporta:
1. Tarea (id del BACKLOG) y rama.
2. Archivos creados o cambiados.
3. Tabla de métricas: métrica → objetivo → resultado.
4. Comando exacto para verificar, y su salida.
5. Decisiones tomadas (con ADR) y preguntas abiertas para el usuario.
