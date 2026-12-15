# Requisitos del producto

> Dueño de este archivo: **sesión orquestadora**. Las demás sesiones lo leen y no lo editan. Si encontrás un requisito que falta o que se contradice, anotalo como pregunta abierta en tu reporte.

Cada requisito tiene un id (`RF-` funcional, `RNF-` no funcional). Las tareas del [BACKLOG](BACKLOG.md) y los ADR citan estos ids.

## Funcionales

| Id | Requisito | Cómo se mide |
|---|---|---|
| RF-01 | Catálogo único de opciones extraídas de 14 fuentes (HoneCtrl excluido, ver P-05 en el BACKLOG; de tiny11builder solo hechos, ver P-06), con procedencia de cada cambio (proyecto, commit, archivo, línea). | 100% de los átomos con procedencia válida según el esquema. |
| RF-02 | Detectar edición (familia), build, UBR y arquitectura de Windows al arrancar. | Casos de prueba de entorno pasan en todas las VMs del laboratorio. |
| RF-03 | Mostrar solo las opciones compatibles con el entorno detectado. Las que no tienen evidencia se muestran marcadas como "sin verificar". Existe un modo oculto que muestra las incompatibles en gris, con el motivo. | Casos de prueba de filtrado pasan en PS y en C#. |
| RF-04 | **Pedir administrador al inicio.** El programa se eleva al arrancar (UAC) y muestra todas las opciones compatibles, indicando en cada una si afecta al usuario o a todo el sistema. Si el usuario rechaza el UAC, sale con un mensaje claro y sin cambiar nada. *(P-13 reemplaza el requisito original de arrancar sin administrador.)* | Prueba en VM: aceptar y rechazar el UAC. |
| RF-05 | **Aplicar al usuario correcto.** El lanzador guarda el **SID del usuario que abrió el programa** antes de elevar. Los cambios de usuario se aplican siempre sobre `HKU\<SID>` de ese usuario, nunca sobre el HKCU del proceso elevado. Si el programa se abre ya elevado, se determina el usuario de la sesión de escritorio; si no se puede, no se aplica ningún cambio de usuario y se avisa. | Prueba en VM con elevación por la misma cuenta y por otra (cuenta estándar más credenciales de admin). |
| RF-06 | Antes de cada cambio se guarda el estado previo; todo cambio reversible se puede revertir. El formato de respaldo es compartido: lo que respalda PS lo restaura C# y al revés. | Casos de prueba de ida y vuelta (aplicar → revertir → estado idéntico) en las dos implementaciones. |
| RF-07 | Dos implementaciones que consumen **el mismo catálogo**: primero PowerShell (texto, portable, `irm \| iex`), después una GUI en C# (pospuesta hasta tener la de PowerShell en uso, P-19). | Las dos pasan el 100% de los casos de `pruebas/vectores/` que les corresponden. |
| RF-08 | **Multi idioma.** Todo texto visible (interfaz, catálogo, mensajes, errores) sale de claves de traducción, nunca de literales. **Por ahora solo existe español (`es`).** Agregar un idioma tiene que ser agregar un archivo de recursos, sin tocar código. | Ver detalle abajo. |
| RF-09 | Avisar cuando el equipo está unido a un dominio o administrado por MDM, y marcar los átomos de directiva que esas políticas pueden pisar. | Caso de prueba de entorno con dominio simulado. |
| RF-10 | Detectar cambios que se deshicieron solos, por ejemplo después de una actualización de Windows. | Caso de prueba: aplicar, modificar por fuera, volver a detectar. |
| RF-11 | Crear un punto de restauración (si está habilitado) antes de aplicar cambios de sistema. | Prueba en VM. |
| RF-12 | Registro de auditoría local de qué se aplicó, cuándo, por quién y con qué resultado. | El registro reproduce la secuencia exacta de la prueba de punta a punta. |
| RF-14 | **Microsoft como fuente preferida.** Cada átomo busca respaldo en documentación oficial de Microsoft (plantillas ADMX, Policy CSP, Microsoft Learn, ayuda de cmdlets) y la registra en su procedencia junto a los proyectos. Los proyectos quedan como fuente de descubrimiento; Microsoft, como fuente del hecho. | Porcentaje de átomos con respaldo de Microsoft, informado por tipo y por fuente; lista de los que no lo tienen. |
| RF-13 | Cumplir las licencias de las fuentes según `docs/licencias/`. El código se licencia **GPL-3.0-or-later** y no habrá versión cerrada ni comercial. El catálogo de hechos se publica como **CC0** (sin exigir atribución). Para que todo el catálogo pueda ser CC0, **ningún fragmento de código se copia literal de una fuente**: todo comando o script lo redacta el proyecto a partir de la documentación de Microsoft o de los hechos extraídos. | Checklist de `docs/licencias/reglas-para-el-catalogo.md` en verde. |
| RF-15 | **Consola de PowerShell: manejo con teclado.** Las opciones se recorren con las flechas, se marcan o desmarcan con espacio y se aplican con `A`, sin escribir números ni apretar Enter para elegir. Todo se maneja con teclas sueltas, también revertir. | Todas las acciones alcanzables solo con flechas, espacio y teclas sueltas; 0 preguntas que pidan escribir un número. |
| RF-16 | **Interfaz gráfica de C#: interruptores.** Cada opción es un interruptor que se activa y desactiva con el mouse y también con el teclado. No copia el manejo de la consola (RF-15). | 100% de las opciones y acciones alcanzables solo con el mouse, y también solo con el teclado. |

### Detalle de RF-08 (multi idioma)

- **Idioma base:** español rioplatense (voseo: "hacé clic", "querés"), bajo la etiqueta `es`. Es el único con traducciones por ahora.
- **Claves:** los textos del catálogo usan claves derivadas del id (por ejemplo `atomo.<id>.titulo`, `tema.<id>.descripcion`). Los textos de la interfaz tienen su propio espacio de claves (`ui.*`, `error.*`).
- **Archivos de recursos:** un archivo por idioma y por espacio (formato definido por el contrato de la sesión A), compartido por PS y C#.
- **Cadena de respaldo:** idioma del sistema (`Get-UICulture` / `CultureInfo.CurrentUICulture`) → `es`. Una clave que falta en todos los idiomas es un **error de build**, no un texto vacío.
- **Prohibido:** concatenar fragmentos traducidos para armar una frase. Usar plantillas con marcadores con nombre (`{nombre}`), con soporte de plurales.
- **Formatos:** números y fechas con la cultura activa, nunca a mano.
- **Métricas:** 100% de claves usadas presentes en `es`; 0 claves huérfanas; 0 literales visibles en el código de interfaz, controlado por un chequeo automático.

## No funcionales

| Id | Requisito | Cómo se mide |
|---|---|---|
| RNF-01 | **Reproducible:** las mismas fuentes (commits fijados en el lock) producen un catálogo idéntico byte a byte. | Dos corridas seguidas con el mismo hash SHA-256. |
| RNF-02 | **Medible:** cada fase tiene métricas numéricas de terminado, y quien entrega las informa. | Cada reporte de sesión incluye la tabla de métricas. |
| RNF-03 | **Trazable:** cada decisión de diseño está en un ADR; cada tarea en el BACKLOG con su criterio de terminado. | Revisión cruzada: 0 decisiones sin ADR. |
| RNF-04 | Motor PowerShell compatible con **Windows PowerShell 5.1** (el que trae Windows) y con PowerShell 7. | Las pruebas Pester corren en los dos. |
| RNF-05 | Plataformas soportadas: Windows 10 22H2, Windows 11 y Windows Server (ediciones con experiencia de escritorio), x64 y arm64. | Matriz del laboratorio. |
| RNF-06 | Portable: sin instalador; no deja nada fuera de su carpeta salvo los respaldos y el registro de auditoría, en una ruta documentada. | Diff del sistema de archivos antes y después en VM. |
