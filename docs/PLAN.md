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

### Alcance de la 0.1 a la 0.4 (P-27)
Solo **PowerShell, Windows 11 Pro x64 y español**. Cada etapa deja una versión que se puede usar, así que se puede frenar en cualquiera sin perder lo hecho. Orden de prioridad:

### Etapa 2 · Versión 0.1: registro completo
- A: extracción de registro (usuario, sistema y directivas) de las 14 fuentes, solo lo que sirve en Windows 11 Pro x64, ordenado según RF-17 a RF-19. Lo que es de otra edición o versión se anota y se deja para después.
- B: consola desplegable, interruptor "Opciones avanzadas" y paquete portable.
- R: una sola revisión, al final de la etapa.

### Etapa 3 · Versiones 0.2 y 0.3: los demás tipos
- 0.2: servicios y tareas programadas.
- 0.3: aplicaciones preinstaladas, características de Windows y comandos que se puedan revertir. Los irreversibles van en "Opciones avanzadas".

### Etapa 4 · Versión 0.4: cierre para Windows 11 Pro x64
Corrección de lo que aparezca en uso, revisión y paquete.

### Etapa 4b · Versión 0.5.0: Activar y Desactivar (P-54, P-55, P-58)
Cada opción reversible lleva los dos sentidos y muestra su estado actual; las de más de dos valores, un desplegable. Solo con las opciones que ya están.

### Etapa 4c · Versiones 0.6.0 y 0.7.0: lo que había quedado afuera (P-53, P-58)
Revisión a mano, con pruebas de que hace efecto. Entra solo lo comprobado.
- 0.6.0: contradictorios, otros programas y registro de una sola fuente.
- 0.7.0: aplicaciones, tareas y servicios de una sola fuente.

### Etapa 4d · Versión 0.8.0: modo superadministrador (P-52, P-58)
Solo ese modo, sobre la 0.7.0 ya publicada: prueba en la VM, aprobación del contrato por A, revisión a fondo de R y paquete.

### Etapa 5 · Versión 1.0.0: PowerShell final, para todas las ediciones (P-35)
- A: requisitos de edición, versión y arquitectura de cada opción, con evidencia, y las opciones que se dejaron afuera por ser de otra edición o versión.
- B y D: pruebas en las plataformas de RNF-05, elevación con otra cuenta y equipos administrados por una empresa.
- F: CI. R: revisión final.

### Después de la 1.0.0
Versión C# (P-19, P-26), otros idiomas y opciones descartadas (X-02).

### Cómo se ahorra uso (P-28)
- **Una sesión nueva por tarea (P-63).** A, B, D y R son roles, no sesiones fijas. La orquestadora abre una sesión con un encargo corto (commit de partida, archivos, límites y criterio de terminado); la sesión entrega y se archiva. Medido el 2026-12-24: cada pedido releía entre 165.000 y 300.000 tokens de conversación, y eso fue la mayor parte del gasto.
- Como mucho dos sesiones trabajando a la vez. D y R, solo cuando hace falta.
- Un encargo cubre todo lo que toca el mismo hilo: si un arreglo necesita datos y pantalla, lo hace una sola sesión con permiso para las dos carpetas, en vez de dos que se escriben.
- Lo mecánico (volumen en la VM, paquete, copias) va con un modelo más barato; el código delicado y la revisión, con el principal.
- La orquestadora también se reemplaza por una nueva al terminar cada versión, o antes si su conversación pasa de 150.000 tokens. Lo necesario para seguir está en BACKLOG, PLAN y la nota de estado.
- Una revisión por versión, no por tarea. Aparte, solo los cambios de diseño, antes de programarlos.
- Un mensaje por entrega, completo: sin acuses de recibo ni avisos de avance. Si no hay nada que decidir ni entregar, no se manda.
- Nadie empieza hasta que lo que necesita esté cerrado y con su hash.
- En paralelo, solo trabajos que no dependen entre sí.
- Las pruebas largas las espera el programa, no una sesión mirando.
- Ninguna prueba larga corre a ciegas (T-030): muestra cada resultado apenas sale, corta en la primera falla que la invalida y avisa si se atrasa.
- Antes de una prueba larga, un ensayo corto de lo nuevo. Mientras corre una prueba que decide una publicación, nada pesado en la PC.
- Las pruebas completas en la VM se corren una vez, al cerrar cada versión; en el medio, solo las de lo que cambió.
- Reportes de hasta 15 renglones, sin documentos nuevos salvo los que pide el contrato.

## Formato de reporte de cada sesión

Al terminar una tarea, toda sesión reporta:
1. Tarea (id del BACKLOG) y rama.
2. Archivos creados o cambiados.
3. Tabla de métricas: métrica → objetivo → resultado.
4. Comando exacto para verificar, y su salida.
5. Decisiones tomadas (con ADR) y preguntas abiertas para el usuario.
