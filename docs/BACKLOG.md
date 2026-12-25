# Backlog

> Dueño de este archivo: **sesión orquestadora**. Es la única fuente del estado del proyecto. Las sesiones no lo editan: reportan, y la orquestadora lo actualiza.

Estados: `pendiente` · `en curso` · `en revisión` · `hecha` · `bloqueada`.
Requisitos citados: ver [REQUISITOS](REQUISITOS.md). Etapas: ver [PLAN](PLAN.md).

## Etapa 0 · Fundaciones

| Id | Tarea | Dueño | Depende de | Estado | Criterio de terminado |
|---|---|---|---|---|---|
| T-001 | Contrato v1 borrador (fase A1): arquitectura, esquemas (átomo, agrupación, respaldo, textos, ediciones), ADRs, ejemplos, validador | A | — | hecha (integrada en `main`) | Ejemplos válidos 100% pasan; inválidos 100% fallan por el motivo esperado; cada campo con descripción; ≥1 ejemplo por tipo de átomo; claves de texto y recursos `es` según RF-08 |
| T-002 | Auditoría de licencias de las 15 fuentes | E | — | hecha (integrada en `main`) | 15/15 con SPDX, SHA y URL permanente; cada obligación citada; reglas para el catálogo escritas |
| T-003 | Revisión del contrato por consumidores (PS 5.1 y C# `System.Text.Json`) | R | T-001 | hecha (integrada en `main`; 28 hallazgos, 9 bloqueantes; la prueba en C# no se ejecutó por falta del SDK y pasa a T-012) | Informe en `docs/revisiones/T-003.md`; cada hallazgo con severidad y propuesta; se prueba cargar los ejemplos desde PS 5.1 y desde un programa C# mínimo |
| T-002b | Actualizar `docs/licencias/` con las decisiones P-04, P-05, P-06 y P-08 (GPL-3.0-or-later para el código, CC0 para el catálogo de hechos, HoneCtrl y tiny11builder solo hechos) y verificar si los términos de Hone restringen el uso de la información | E | T-002 | hecha (integrada en `main`; HoneCtrl excluido) | Reglas actualizadas; veredicto sobre Hone con cita de la cláusula; licencia efectiva definida para cada clase de átomo |
| T-004 | Aplicar la revisión y congelar el contrato v1.0.0 | A | T-003, T-002b | hecha (contrato 1.0.0 congelado, etiqueta `contrato-1.0.0`; comprobación final de R sin bloqueantes) | 0 hallazgos bloqueantes abiertos; reglas de licencias incorporadas; `procedencia` admite documentación de Microsoft (ADMX, Policy CSP, Learn, ayuda de cmdlets) como fuente del hecho, además de los proyectos (RF-14); los átomos de código guardan código redactado por el proyecto, nunca copiado literal; incorporadas P-15 a P-18 y D-09; esquemas marcados como congelados |

## Etapa 1 · Rebanada vertical 1: registro HKCU

| Id | Tarea | Dueño | Depende de | Estado | Criterio de terminado |
|---|---|---|---|---|---|
| T-005 | Lock de fuentes (`fuentes/fuentes.lock.json`) y clonado reproducible de los 14 repos | A | T-004 | hecha | 14/14 con URL y SHA; el script clona exactamente esos commits; dos corridas, mismo resultado |
| T-006 | Extracción de átomos de registro HKCU de 2–3 fuentes, con textos `es` | A | T-005 | hecha | 10–30 átomos; 0 inválidos; cobertura por fuente informada; porcentaje con respaldo de Microsoft informado (RF-14); dos corridas con el mismo hash |
| T-006b | Temas y características para los átomos de T-006 (`catalogo/agrupacion/`) y correcciones de la revisión T-010, parte 1 | A | T-006 | hecha | 100% de los átomos alcanzables desde un tema; vectores de característica a plan; I-03 y M-01 a M-06 resueltos |
| T-007 | Vectores compartidos para los átomos de T-006 | A | T-006 | hecha | ≥1 vector por átomo y por regla de filtrado (edición, build, alcance); resueltos los puntos 2 a 5 de "Para tareas posteriores" de `docs/revisiones/T-004.md` |
| T-009a | Laboratorio mínimo: VM descartable que arranca, corre un script, devuelve resultados y se destruye con un solo comando; control que impide correr pruebas de escritura fuera de la VM (P-14) | D | T-004 | hecha | Dos corridas seguidas desde cero con el mismo resultado; la prueba de escritura se niega a correr en la PC del usuario; ensayo de respaldo en crudo de una clave con permisos propios, tipos raros y más de 25 niveles: borrar → restaurar la deja idéntica; lo mismo con un enlace, comprobando que el destino no cambia; con el disco de la VM casi lleno no se aplica ni se revierte nada |
| T-008 | Motor PS mínimo: entorno, filtro, estado, aplicar, respaldo, revertir, textos por clave, interfaz mínima | B | T-004, T-006b, T-009a (puede empezar con ejemplos del esquema y estado simulado) | en revisión (rama `claude/competent-fermat-540e70`, `e43c439`) | 100% de vectores de T-007 en verde en PS 5.1 y 7; 0 literales en la interfaz; Pester en verde, con las pruebas que escriben corridas solo en la VM; resueltos los puntos 1 y 6 a 9 de "Para tareas posteriores" de `docs/revisiones/T-004.md` (el texto del contrato lo escribe A) |
| T-008b | Consola con flechas, espacio y `A` (RF-15, P-25) en lugar del menú con números | B | T-008 | en revisión (rama `claude/competent-fermat-540e70`, `e43c439`) | Pruebas de teclado en verde en PS 5.1 y 7; 0 preguntas que pidan un número; las pruebas de T-008 siguen en verde |
| T-008c | Corregir M2-01 a M2-08 de T-010, parte 2: no dar por hecho un cambio que Windows no recibió, módulos ajenos al elevar y seis menores | B (motor), A (regla: ADR 0016 y vectores) | T-010 parte 2 | en revisión (`9db0f4b`; comprobada por la orquestadora, falta la revisión única de la 0.1) | Cada hallazgo con una prueba que falla sin la corrección; el caso de la app empaquetada bloquea en la VM; todo en verde en PS 5.1 y 7 |
| T-009 | Prueba de punta a punta en la VM del laboratorio | D | T-006, T-008, T-009a | pendiente (se hace una vez, al cerrar la 0.1, P-28) | Aplicar → revertir deja el registro idéntico (diff vacío); script de prueba repetible |
| T-009b | Ensayo con UAC encendido: si la copia privada del registro llega a la ventana elevada, y aceptar o rechazar el permiso real | D | T-010 parte 2 | pospuesta para la 1.0.0 (P-28, P-35): la comprobación de T-008c protege igual | Respuesta medida a cada pregunta, en dos corridas iguales, o motivo por el que la VM no lo permite |
| T-010 | Revisión cruzada de la rebanada 1 | R | T-006…T-009 | en curso (partes 1 y 2 hechas: el motor es integrable, pero no apto para uso real hasta cerrar T-008c) | Informe en `docs/revisiones/T-010.md`; 0 hallazgos bloqueantes |

## Camino a la 0.4, Windows 11 Pro x64 (P-27)

| Id | Tarea | Dueño | Depende de | Estado |
|---|---|---|---|---|
| T-011 | Agrupación según RF-17 a RF-19 y extracción de registro (HKCU, HKLM y directivas) de las 14 fuentes para Windows 11 Pro x64 | A | T-008c (regla) | en revisión: 598 de 598 candidatos decididos (`742777d` y ajustes finales; P-31 a P-33) |
| T-015 | Consola desplegable (RF-17), grupos por característica (RF-18) e interruptor "Opciones avanzadas" (RF-19) | B | T-008c | en revisión (`1f08611`) |
| T-014 | Versión 0.1: prueba completa en la VM, revisión y paquete portable. Incluye que el programa elevado corra desde una carpeta que solo escriba un administrador (M2-02 de T-010, parte 2) | B, R | T-011, T-015 | hecha: integrada y publicada como v0.1.0 |
| T-021 | Comando de una línea para la 0.1.0 (P-41) | B | T-014 | hecha: `get.ps1` publicado |
| T-016 | Versión 0.2: servicios y tareas programadas | A, B | T-014 | hecha: 0.2.0 publicada |
| T-017 | Versión 0.3: aplicaciones preinstaladas, características de Windows y comandos | A, B | T-016 | hecha: 0.3.0 publicada |
| T-018 | Versión 0.4: correcciones del uso, revisión final y paquete | A, B, R | T-017 | terminada: 0.4.0 publicada el 2026-12-23. Falta medir por qué paquetes-real tardó más que en la 0.3 (528 s contra 166 s, con la PC cargada) |
| T-027 | Versión 0.5.0: Activar, Desactivar y desplegables en lugar de preguntas, con las 299 opciones que ya están; ninguna nueva (P-54, P-55, P-58) | A, B, D, R | T-018 | hecha el 2026-12-24: serie 215/216 y la que falló corregida (17/17), VM 572 de 572, paquete exacto 18 de 18 (cb8ed67) |
| T-028 | Versión 0.6.0: los 37 contradictorios, los 17 de otros programas y los 624 de registro de una sola fuente; se publican los que hagan efecto comprobado (P-53, P-54, P-58) | A, B, D, R | T-027 | primer filtro de los 624 hecho. Corregir antes dos defectos menores de la 0.5: con un desplegable abierto, Abajo pasa del último valor a las filas siguientes (Espacio no elige nada ahí); y `-Simular` no muestra opciones de aplicaciones que el programa real sí, como quitar el panel de widgets para las cuentas nuevas |
| T-029 | Versión 0.7.0: los otros 304 de una sola fuente, 111 aplicaciones, 105 tareas y 88 servicios, con las mismas reglas (P-53, P-58) | A, B, D, R | T-028 | pendiente |
| T-030 | Detectar temprano que una prueba en la VM va mal. (1) `correr.ps1` copia la salida al equipo mientras corre. (2) Primero la preparación (cuenta, aplicaciones, espacio), con tope corto y corte si falla. (3) Los casos nuevos, antes que los largos cuando no los afecten. (4) Una falla que invalida lo que sigue corta la corrida; las demás se avisan en el momento. (5) Tiempo esperado por etapa, según corridas anteriores, y aviso si se pasa o si no hay salida nueva. (6) Los casos independientes, en ensayos que se puedan correr solos. (7) Que el mantenimiento automático de Windows no deje en cola las tareas de la prueba. Se prueba con fallas provocadas en cada etapa. Origen: el 2026-12-22 una corrida de 76 minutos mostró su única falla recién al final | D, B | T-018 | hecha el 2026-12-24, usada en las pruebas de la 0.5 |
| T-026 | Versión 0.8.0: modo superadministrador (P-43, P-52, P-58): prueba en la VM, contrato, revisión a fondo, renumerar sus ADR y paquete | A, B, D, R | T-029 | pendiente |

## Camino a la 1.0.0, todas las ediciones (P-35)

| Id | Tarea | Dueño | Estado |
|---|---|---|---|
| T-019 | Otras ediciones y versiones de Windows, arm64, Server, equipos administrados por una empresa y elevación con otra cuenta (RF-05). Incluye revisar lo descartado por no servir en Windows 11 o ser de otra edición (P-53) | A, B | adelantada (P-42): motor (B) en paralelo con la 0.3 |
| T-013 | CI: validador del contrato obligatorio antes de publicar el catálogo (punto 10 de la revisión T-004) | F | pendiente, después de la 0.4 |
| T-020 | Versión 1.0.0: revisión final y paquete | A, B, R | pendiente, después de T-019 y T-013 |

## Después de la 1.0.0

| Id | Tarea | Dueño | Estado |
|---|---|---|---|
| T-012 | Spike C#: cargar el catálogo y pasar los vectores de T-007; interfaz con interruptores (RF-16) | C | pospuesta |

## Preguntas abiertas para el usuario

| Id | Pregunta | Afecta a |
|---|---|---|

## Diferido a propósito

| Id | Tema | Cuándo |
|---|---|---|
| X-01 | Claves que Windows no deja leer ni a un administrador (por ejemplo, de Defender). Por ahora se omiten y se listan con su causa. Pista a probar en la VM: abrirlas con el privilegio de copia de seguridad. | Al final, por decisión del usuario (2026-12-15) |
| X-02 | Revisar las opciones descartadas por contradictorias, sin efecto o dañinas (P-24). Hoy están en `fuentes/COBERTURA.md` y `fuentes/decisiones/`. | Repartida por versión en P-53; lo que no figura ahí, después de la 1.0.0 |

## Decisiones del usuario

| Id | Decisión | Fecha |
|---|---|---|
| P-02 | Windows Server se soporta (RNF-05). La familia `Server` ya está en la tabla de ediciones. | 2026-12-14 |
| P-03 | El repo sale de OneDrive. | 2026-12-14 |
| P-04 | Licencia **GPL-3.0-or-later**. Nunca habrá versión cerrada ni comercial. Si se copia código de Optimizer o Atlas (GPL-3.0-only), la obra combinada queda en GPL-3.0. | 2026-12-14 |
| P-05 | **HoneCtrl excluido por completo**: no es fuente ni pista. Sus términos son demasiado restrictivos (veredicto "dudoso" en T-002b). Decisión final; reemplaza las anteriores. Quedan 14 fuentes. | 2026-12-15 |
| P-13 | **Se pide administrador desde el principio.** Se elimina el modo sin administrador y el relanzamiento para ver opciones de sistema. Costo aceptado: quien no tenga una cuenta de administrador no puede usar el programa. | 2026-12-15 |
| P-08 | El catálogo de hechos se publica como **CC0**: no se exige atribución de ningún tipo. Para que no haya excepciones, ningún código se copia literal de una fuente: los comandos los redacta el proyecto a partir de Microsoft o de los hechos (RF-13, RF-14). | 2026-12-14 |
| P-01 | Textos en español rioplatense (voseo). | 2026-12-14 |
| P-07 | Se publica desde Argentina (Ley 11.723). | 2026-12-14 |
| P-09 | Los cambios que hoy serían scripts se convierten en tipos de datos que entienden los dos motores siempre que se pueda (por ejemplo, "desinstalar apps por patrón"). Lo que no se pueda convertir lo ejecuta la GUI C# llamando a PowerShell. *(La marca "avanzado" se eliminó, ver P-18.)* Métrica: porcentaje de átomos de código sobre el total, que tiene que bajar en cada etapa. | 2026-12-15 |
| P-10 | Los cambios irreversibles se ocultan por defecto, detrás de un interruptor y con advertencia antes de aplicar. | 2026-12-14 |
| P-11 | Se podrá aplicar ajustes de usuario al perfil Default (usuarios futuros), como destino extra de sistema, en la etapa 3 o 4. | 2026-12-14 |
| P-06 | No se pide permiso a nadie. Se toman **hechos** (qué clave, valor, servicio o tarea se cambia), no código. De tiny11builder (sin licencia) solo hechos; sus comandos nunca entran como átomos opacos. | 2026-12-14 |
| P-14 | Toda prueba que no sea de solo lectura corre en máquinas virtuales, nunca en la PC del usuario. Regla 6 de PLAN. | 2026-12-15 |
| P-19 | **La versión C# se pospone** hasta tener la de PowerShell en uso: es más rápida de producir, probar y corregir. Prioridad: un sistema utilizable cuanto antes. | 2026-12-15 |
| P-20 | Se descarga el paquete oficial de PowerShell 7.7.1 para probar también esa versión dentro de la VM. Hash comprobado contra el que publica GitHub. | 2026-12-15 |
| P-21 | Un respaldo dañado se avisa y no frena el programa, salvo que sea el que se quiere revertir. Quedan aprobados los ADR 0014 y 0015. | 2026-12-15 |
| P-22 | Se mantienen los 5 ajustes que Microsoft no documenta y que están en las tres fuentes. | 2026-12-15 |
| P-23 | **Solo se confía en archivos creados por el proyecto.** Nunca se usa ni se distribuye un archivo `hosts` (ni otro archivo listo para usar) de una fuente; si hace falta uno, se crea propio. Se borraron las tres copias que marcaba Defender. | 2026-12-15 |
| P-24 | Las opciones contradictorias, sin efecto o dañinas se descartan **con su motivo anotado** y quedan en una lista para revisarlas más adelante. Ninguna se descarta sin registro. | 2026-12-15 |
| P-25 | La consola de PowerShell se maneja con flechas, espacio para marcar o desmarcar y `A` para aplicar (RF-15). Se descarta el menú con números de T-008. | 2026-12-15 |
| P-26 | La interfaz de C# usa interruptores que se activan también con el mouse (RF-16). El manejo con flechas, espacio y `A` es solo de la consola. | 2026-12-15 |
| P-27 | **De la 0.1 a la 0.4, solo PowerShell para Windows 11 Pro x64**, la edición del usuario, en español. Todo lo demás queda para después. *(P-35 cambió el número: decía 1.0.0.)* | 2026-12-15 |
| P-28 | Se prioriza gastar poco uso: trabajan A y B, una revisión por versión y pruebas completas solo al cerrar cada una. | 2026-12-15 |
| P-29 | Las opciones se ordenan en grupos desplegables: los conjuntos de las fuentes se dividen en partes y todo lo de una misma característica o aplicación va junto (RF-17, RF-18). | 2026-12-15 |
| P-30 | Lo irreversible se muestra solo con "Opciones avanzadas" activado (RF-19). Es el nombre del interruptor de P-10; no vuelve la categoría que eliminó P-18. | 2026-12-15 |
| P-31 | **Nunca se debilita la seguridad de Windows**, aunque lo hagan todas las fuentes. El propósito es optimizarla: sí entra quitar o apagar componentes obsoletos o con fallas conocidas. | 2026-12-15 |
| P-32 | Entran los cambios que están en dos o más fuentes, y los de una sola fuente si Microsoft documenta el cambio exacto. El resto se anota para revisarlo más adelante (P-24, X-02). | 2026-12-15 |
| P-33 | Precisión de P-31: desactivar una función de protección que solo sirve en equipos portátiles y no aporta en una PC de escritorio (por ejemplo, Encontrar mi dispositivo) no cuenta como debilitar la seguridad. Se publica con una advertencia para quien use una notebook. | 2026-12-15 |
| P-34 | Se incluyen las opciones que apagan el ingreso con huella y con la cara, por decisión del usuario. Llevan advertencia y ningún conjunto las incluye. Es una excepción puntual a P-31. | 2026-12-15 |
| P-35 | **La 1.0.0 es la versión final de PowerShell, compatible con todas las ediciones** de RNF-05. La versión terminada para Windows 11 Pro x64 es la 0.4. | 2026-12-15 |
| P-36 | **No se repiten opciones ni categorías.** Una misma opción puede aparecer en dos o más categorías si tiene relación real con cada una: es la misma, con el mismo nombre, y se marca y se aplica una sola vez. Nunca hay dos categorías iguales o casi iguales, ni dos opciones que hagan lo mismo con distinto nombre. Un conjunto solo se ofrece si sus partes son de dos o más grupos. Se sacan los 4 de la primera 0.1, que repetían grupos. | 2026-12-15 |
| P-37 | El detalle de cada opción muestra exactamente lo que hace y sus fuentes (RF-20). | 2026-12-16 |
| P-38 | Las opciones se escriben como preguntas de sí o no, empiezan con un verbo y nunca van en negativo. En pantalla se elige Sí o No, no una X (RF-21). | 2026-12-16 |
| P-39 | **Apagar Windows Update y todo lo que depende de él se incluye** (servicios, tareas y directivas), para máquinas que tienen que quedar sin actualizaciones. Es una excepción pedida a P-31: va en su propio grupo, con riesgo alto y una advertencia clara, y se puede revertir. Defender, el firewall y el resto siguen protegidos por P-31. | 2026-12-21 |
| P-40 | La 0.1 se publica en `MaxnelOne/windows-optimizer`, reemplazando su historial por el de este proyecto. | 2026-12-21 |
| P-41 | Además del `.zip`, el programa se puede abrir con un comando de una línea (`get.ps1`, con huella comprobada) El `.exe` se descartó: el release es el `.zip` mínimo. | 2026-12-21 |
| P-42 | Llegar a la 1.0.0 en esta tanda de uso. Lo que no dependa de otra versión se adelanta en paralelo. | 2026-12-21 |
| P-43 | El modo súper administrador (rama `claude/super-administrador-5d13ed`) entra en la 0.4, después de probarlo en una VM de Hyper-V con Windows completo, de que A apruebe su contrato y de la revisión de R. Al integrarlo se renumeran su T-021 y sus ADR 0019 y 0020, que chocan. | 2026-12-21 |
| P-44 | Cada versión que se publica tiene su release en GitHub, con su etiqueta `vX.Y.Z` y su `.zip` mínimo, y los anteriores quedan. En el mismo paso, `get.ps1` pasa a bajar esa versión y a exigir su huella. | 2026-12-21 |
| P-45 | Dentro de las VM de prueba se puede modificar e instalar lo que haga falta sin pedir permiso, también aceptar los términos de lo que se instala. No vale para la PC ni para usar cuentas del usuario. | 2026-12-22 |
| P-46 | Todo lo irreversible va a la vista, con un aviso muy resaltado. Reemplaza P-30 y la parte de P-10 y P-18 que lo ocultaba. Lo que borra datos de la persona lleva el mismo trato aunque el componente vuelva. | 2026-12-22 |
| P-47 | *(Reemplazada por P-52.)* El modo superadministrador (P-43) es lo último de la 0.4: no se integra ni se prueba hasta que todo lo demás de la 0.4 esté cerrado. | 2026-12-22 |
| P-48 | La 1.0.0 incluye Windows 10 LTSC 2021 (19044). LTSC 2019 (17763) queda fuera del soporte. | 2026-12-22 |
| P-49 | La versión de Windows no bloquea el programa: se aclara qué versiones se probaron y se soportan, y quien use otra queda fuera del soporte. | 2026-12-22 |
| P-50 | La 1.0.0 prueba y soporta Windows Server 2025 (26100) y 2022 (20348). Server 2019 (17763) queda fuera del soporte; por P-49, el programa abre igual y avisa. | 2026-12-22 |
| P-51 | La 1.0.0 prueba y soporta también Windows 11 25H2 (26200), si se consigue su imagen oficial de Microsoft. Si no, queda fuera del soporte: abre y avisa. *(D2 la buscó el 2026-12-22 y no hay imagen oficial sin registrarse: queda fuera.)* | 2026-12-22 |
| P-52 | **El modo superadministrador (P-43) pasa a la 0.5.** La 0.4 se publica sin él apenas pase sus pruebas. Reemplaza a P-47. | 2026-12-22 |
| P-53 | **Lo descartado se vuelve a revisar por versión, caso por caso; nada entra solo por sumar.** 0.5: lo que Windows no deja escribir a un administrador (6), con el modo superadministrador. 0.6.0: lo de una sola fuente (928), a mano y con pruebas de que hace efecto. 1.0.0: lo que no sirve en Windows 11 (151) y lo de otra edición o de empresa (23), donde sí sirva. P-31 sigue rigiendo. Los contradictorios (37) y los de otros programas (17), en la 0.6.0 (P-54). | 2026-12-22 |
| P-54 | **En la 0.6.0 las opciones reversibles dejan de ser preguntas de Sí o No: son un título ("Limpieza automática del disco") con su estado (Activada o Desactivada) y se pueden activar y desactivar.** Con eso entran a revisión los valores opuestos y el resto de los contradictorios, también los 5 de accesibilidad: cada persona sabe si presta su computadora. Los de otros programas entran en la misma versión. Lo irreversible sigue con su aviso (P-46). | 2026-12-22 |
| P-55 | Las opciones con más de dos valores van en la 0.6.0 como un desplegable con cada valor adentro; al elegir uno se desmarcan los otros, como ya hace el programa con las opciones que se excluyen. Del resto del borrador del ADR 0024 siguen las recomendaciones U-1 a U-4: el estado describe la función de Windows; desactivar una directiva la quita; sin evidencia dice "Sin configurar"; sin sentido contrario conocido queda un solo sentido y Revertir. | 2026-12-22 |
| P-56 | **Se cambia el orden: la 0.5.0 es Activar y Desactivar con la revisión de lo descartado, y el modo superadministrador pasa a la 0.6.0.** Donde P-52 a P-55 dicen 0.5, léase 0.6.0, y al revés; lo que Windows no deja escribir a un administrador va con el superadministrador. | 2026-12-22 |
| P-57 | Cada versión tiene que revertir los respaldos de las anteriores. Que una versión vieja revierta los de una más nueva no es requisito ni se prueba. | 2026-12-22 |
| P-58 | **La 0.5 se separa: 0.5.0, Activar y Desactivar con las opciones que ya están; 0.6.0, contradictorios, otros programas y registro de una sola fuente; 0.7.0, aplicaciones, tareas y servicios de una sola fuente; 0.8.0, superadministrador, con lo que Windows no deja escribir a un administrador.** Después, la 1.0.0. Reemplaza los números de versión de P-52 a P-56. | 2026-12-22 |
| P-59 | **No se repite la prueba larga de Defender: se publica como no probada por completo.** Se cortó al apagarse la PC. Parcial: con Windows Update apagado y conexión, a los 450 minutos de encendida la VM no había actualizado sus firmas sola. A pedido sí se actualiza. | 2026-12-23 |
| P-60 | **Títulos de la 0.5 aprobados:** el nombre de la función, corto y sin verbo; los permisos dicen a qué dan acceso ("Acceso a tu calendario"). El estado concuerda con cada título (Activado, Activada, Activados, Activadas). | 2026-12-24 |
| P-61 | **Lista de la 0.5:** los valores de un desplegable se abren debajo de la opción, en la misma lista, como en el prototipo aprobado (se descartó la página aparte). La descripción de abajo muestra siempre el título completo de la fila marcada. | 2026-12-24 |
| P-62 | **Pantalla de la 0.5 aprobada** (claude/t-027-interfaz, 7110c1d). Las descripciones y advertencias dicen a qué valor corresponden: "Con «Desactivado»: …". | 2026-12-24 |
| P-63 | **Sesiones nuevas para cada tarea**, para no gastar en releer conversaciones largas; las que no se usan se archivan, también la orquestadora si otra puede reemplazarla. | 2026-12-24 |
| P-15 | **Respaldo en crudo.** Que una clave tenga permisos propios, un tipo de dato raro o muchos niveles deja de impedir el cambio: se respalda tal cual está. Valores: número de tipo y bytes originales. Claves que se borran enteras: copia fiel de la clave con sus permisos. Cada motor tiene que poder restaurar lo que guardó el otro. | 2026-12-15 |
| P-16 | **Los enlaces de registro se respaldan como enlaces y se recrean al revertir** (destino, bytes originales y permisos), así que la opción es reversible. Nunca se sigue el enlace: no se lee ni se borra nada del destino como si fuera propio. Solo si el ensayo en la VM muestra que Windows no deja recrear cierto tipo de enlace, ese caso se trata como irreversible (P-10). Reemplaza la versión anterior, que los daba por irreversibles. | 2026-12-15 |
| P-17 | **Primero se respalda todo, después se cambia.** Antes de tocar nada: se lee el estado previo de todos los cambios elegidos, se calcula el espacio necesario y se comprueba que alcance con margen para todo el proceso, se escribe el respaldo completo y se relee. Si algo de eso falla, se avisa la causa y no se cambia nada hasta resolverla. | 2026-12-15 |
| P-18 | **Se elimina la categoría "avanzado".** Un comando que sabe consultar el valor inicial, lo guarda en el respaldo y puede reponerlo es una opción reversible común. Si no puede, es irreversible y sigue P-10. | 2026-12-15 |

## Decisiones de la orquestadora

| Id | Decisión | Motivo |
|---|---|---|
| D-01 | La fecha de extracción (`extraido_el`) va en el manifiesto de cada corrida, no en cada átomo. | RNF-01: los átomos tienen que ser idénticos byte a byte entre corridas. |
| D-02 | B y C pueden agregar claves `ui.*` y `error.*` en sus ramas de tarea; el validador las controla y R las revisa. Las claves `atomo.*` y `tema.*` siguen siendo de A. | Evita que A sea un cuello de botella para textos de interfaz. |
| D-03 | Clasificación provisoria de ediciones: IoTEnterpriseS → LTSC; ProfessionalEducation → Education. Ambas con evidencia `inferido` hasta que el laboratorio (D) las verifique. | Desbloquea el contrato; la verificación queda medible. |
| D-04 | El alcance de `energia` y de las tareas programadas se trata como sistema hasta que el laboratorio diga lo contrario. | Criterio conservador: pedir admin de más no rompe nada. |
| D-05 | En T-004 se congelan solo el núcleo del contrato y el tipo `registro`. Los otros 13 tipos quedan provisionales y cada uno se congela al cerrar su rebanada. | Recomendación de R (S-01). Coherente con las rebanadas verticales: no se congela lo que nadie ejercitó. |
| D-06 | Se quita `tipo_dato` de los tipos que no son `registro`. | Recomendación de R. Cambia los ids, así que se hace ahora, que no hay átomos reales. |
| D-07 | `alcance` pasa a decir solo **a quién afecta** un cambio (al usuario o a todo el sistema). No decide permisos ni oculta opciones, porque el programa siempre corre elevado (P-13). Con eso H-02 deja de ser un problema de permisos: las ramas de directivas de HKCU son de alcance usuario y se escriben elevado sobre `HKU\<SID>`. | Simplifica el contrato. El dato se conserva porque define el destino del cambio y lo que se informa al usuario. |
| D-08 | Licencias por parte: datos, textos y comandos del catálogo en CC0; esquemas, herramientas, motores y textos de interfaz (`ui.*`, `error.*`) en GPL-3.0-or-later. | Los esquemas son parte del programa, no hechos. Confirma lo que dejaron A (T-004) y E (T-002b). |
| D-09 | `eliminar_clave` queda provisional hasta probar en la VM el respaldo en crudo de P-15. Del tipo `registro` se congelan ahora `establecer_valor`, `eliminar_valor` y `crear_clave`. | El formato de la copia de una clave entera hay que probarlo escribiendo, y eso solo se hace en la VM (P-14). Los ajustes de la rebanada 1 no necesitan borrar claves. |
| D-10 | Revertir sigue la misma regla que aplicar (P-17): antes de empezar se comprueba que se puede leer el respaldo completo y que hay espacio para registrar el resultado. Si no, la reversión no se inicia. | Confirmado por el usuario (2026-12-15). |
| D-11 | Se quita `recomendacion: avanzada` de la agrupación. | Coherente con P-18. Quitarla después de congelar sería un cambio MAYOR; volver a agregarla, no. |
| D-12 | `vista: 32` se rechaza por defecto en 1.0.0 y solo se admite en una lista cerrada de ramas que Windows redirige de verdad, con evidencia de Microsoft. | N-01 de la revisión T-004: en las claves compartidas, un mismo cambio tenía dos ids. Ampliar la lista después es compatible; achicarla, no. |
| D-13 | Los 5 respaldos imposibles que el validador acepta (punto 1 de la revisión T-004) se controlan en las pruebas de los motores, no en el esquema. | Recomendación de R. Ningún motor correcto los escribe, y endurecer el esquema reabriría la revisión sin beneficio para el usuario. |
| D-14 | Apenas cierren las rebanadas de registro se arma una versión 0.1 utilizable solo con ajustes de registro; los demás tipos se suman después (etapa 2b). | Lleva a la práctica P-19. El registro es el tipo con más opciones y el único congelado. |
| D-15 | Al aplicar se exige espacio para aplicar **y** para revertir todo después. | Hallazgo H4 de T-009a: con el espacio justo se podía aplicar y no revertir. Cumple P-17. |
| D-16 | Si otra cuenta ocupó la carpeta de respaldos o el bloqueo del programa, no se borra nada ajeno: se frena y se dice qué lo impide y cómo resolverlo. | Hallazgo H5 de T-009a: no hay pérdida de datos ni permisos de más, solo un bloqueo. |
