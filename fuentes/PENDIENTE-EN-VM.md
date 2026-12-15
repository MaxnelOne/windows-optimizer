# Pendiente de probar en Windows real (T-009)

Nada de esto está probado: en la PC del usuario solo se lee (P-14). Los 26 átomos de T-006 se validaron contra el contrato y
con registros simulados. Falta ver **qué hace Windows**. Todo se prueba en la máquina virtual.

## Para cada átomo

1. Anotar edición y build. Probar al menos en Windows 11 y Windows 10 22H2 (19045).
2. Aplicar y releer: queda `aplicado`. Si Windows lo rechaza o lo repone solo, anotar el resultado (`PROTEGIDO`).
3. Mirar el efecto **antes** de reiniciar nada, después de reiniciar el Explorador y después de cerrar sesión. El menor paso que
   alcanza es el `requiere` correcto. Lo que dice hoy es un criterio prudente, no una medición.
4. Revertir: el registro vuelve igual (diff vacío) y el efecto desaparece.
5. Repetir los pasos 2 y 4 habiendo elevado con otra cuenta: cambia la persona que abrió el programa, no la que elevó.

Con lo que salga se corrigen `requiere`, textos y requisitos en `decisiones/registro-hkcu.json`, con evidencia `laboratorio`.

## Lista

| Átomo | Qué hace | Pide hoy | Efecto que hay que ver | Dudas de este átomo |
|---|---|---|---|---|
| `reg-a0539871c23b629d` | Desactivar la aceleración del mouse | cerrar_sesion | En Configuración, "Mejorar la precisión del puntero" queda apagada; el puntero no acelera | ¿Rige sin cerrar sesión? ¿Alcanza con este valor, o los umbrales en 6 y 10 lo cambian? |
| `reg-ca0fa49c76e6595c` | Ocultar Galería del panel del Explorador | reiniciar_explorer | Galería no está en el panel del Explorador | Build mínimo 22000 inferido: ¿desde qué build existe Galería? `Software\Classes` es un enlace a `HKU\<SID>_Classes`: ¿se escribe y se limpia la clave a través de él? |
| `reg-95f9a7d5504107df` | Ocultar Inicio del panel del Explorador | reiniciar_explorer | Inicio no está en el panel del Explorador | Build mínimo 22000 inferido: ¿desde qué build tiene efecto? Mismo enlace que Galería. Con `8ab34d60`, ¿qué abre el Explorador? |
| `reg-529f85c03bff6292` | No abrir la barra de juegos con el control | cerrar_sesion | El botón central del control no abre la barra de juegos; Windows + G sí | Hace falta un control físico: si la VM no lo permite, comprobar solo el interruptor de Configuración. ¿Existe en Windows 10? |
| `reg-e4b2cf7ae5537601` | No aprender de lo que escribís a mano | cerrar_sesion | El interruptor de personalización de entrada manuscrita y escritura queda apagado | ¿Queda apagado con este solo, o hace falta también `798dbbdf` y `76016d80`? |
| `reg-798dbbdf251e8bb1` | No aprender de lo que escribís con el teclado | cerrar_sesion | El mismo interruptor | Lo mismo, con `e4b2cf7a` y `76016d80` |
| `reg-76016d80952dcb7f` | No usar tus contactos para las sugerencias de escritura | cerrar_sesion | El mismo interruptor | Sin respaldo de Microsoft: ¿tiene algún efecto visible por sí solo? |
| `reg-5af8eee3a21639b0` | Poner en cero la cantidad de pedidos de opinión | cerrar_sesion | La frecuencia de comentarios queda en "Nunca" | Va junto con `PeriodInNanoSeconds`: probar los dos, con las tres variantes del período de la fila siguiente |
| `reg-2c6a1d0adb473681` | Poner en cero el tiempo entre pedidos de opinión | cerrar_sesion | La frecuencia de comentarios queda en "Nunca" | Va junto con `5af8eee3`. Medir tres variantes, siempre con la cantidad en 0: período DWORD 0, QWORD 0 y borrado. ¿Con cuáles Configuración muestra "Nunca"? A favor de DWORD: lo documenta Microsoft y así lo escriben optimizer y thisiswin11. En contra: la misma página da 864000000000 para "Una vez al día", que no entra en un DWORD. winutil y win11debloat lo borran |
| `reg-f8ca846fba9f4910` | Desactivar el reconocimiento de voz en línea | cerrar_sesion | El reconocimiento de voz en línea queda apagado; el dictado que lo usa no funciona | ¿Deja de andar también el dictado de Windows + H? El texto de riesgo lo da a entender |
| `reg-7b16d9901565d668` | Desactivar el identificador de publicidad | cerrar_sesion | El interruptor del identificador de publicidad queda apagado | Microsoft lo documenta en HKLM: confirmar que en el usuario mueve el interruptor |
| `reg-b507fed3b670e7dc` | Mostrar los archivos ocultos | reiniciar_explorer | Se ven los archivos ocultos y no los protegidos del sistema | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-bc7f093c39f64942` | Mostrar las extensiones de los archivos | reiniciar_explorer | Se ven las extensiones de todos los archivos | ¿Hace falta reiniciar el Explorador, o cambia solo? Microsoft describe el valor al revés: confirmar que 0 las muestra |
| `reg-8ab34d60af0d8aba` | Abrir el Explorador en Este equipo | reiniciar_explorer | Una ventana nueva del Explorador abre Este equipo | Sin respaldo de Microsoft. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-690b345894a58fc8` | Ocultar el botón Vista de tareas | reiniciar_explorer | El botón Vista de tareas no está; Windows + Tab funciona | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-4ea60cdaabb79f34` | Quitar las sugerencias del menú Inicio | reiniciar_explorer | El interruptor de recomendaciones de Inicio queda apagado | Build mínimo 22000 inferido: ¿desde qué build tiene efecto? ¿Alcanza con reiniciar el Explorador? |
| `reg-cee817213f454dbe` | No registrar qué aplicaciones abrís | cerrar_sesion | Inicio no muestra las más usadas; el interruptor de seguimiento queda apagado | ¿Hace falta cerrar sesión? ¿Se comporta igual en Windows 10 y 11? |
| `reg-a5d43ce1f457b160` | Alinear a la izquierda los iconos de la barra de tareas | reiniciar_explorer | Los iconos están a la izquierda | Build mínimo 22000 inferido: confirmarlo en 22000. Microsoft documenta otro nombre: confirmar que este también rige. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-9f0649ad21b19c42` | Agregar Finalizar tarea a la barra de tareas | reiniciar_explorer | El menú del icono de una aplicación abierta tiene Finalizar tarea | Build 22621.2506 documentado: ¿no hace nada en 22621.2361? ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-0d47678ed833c3e3` | Desactivar las experiencias personalizadas | cerrar_sesion | El interruptor de experiencias personalizadas queda apagado | ¿Rige sin cerrar sesión? |
| `reg-aa58ea9d7b739878` | Desactivar los avisos de las aplicaciones | cerrar_sesion | El interruptor general de notificaciones queda apagado y no aparecen avisos | Sin respaldo de Microsoft. ¿Se silencian también los de seguridad? El texto de riesgo lo da a entender |
| `reg-c808cf3656af00d9` | Ocultar la búsqueda de la barra de tareas | reiniciar_explorer | No hay cuadro ni icono de búsqueda | ¿Hace falta reiniciar el Explorador, o cambia solo? ¿Es igual en Windows 10? |
| `reg-751ca6fd29635d9f` | Mostrar la búsqueda solo como icono | reiniciar_explorer | La búsqueda es solo un icono | ¿Hace falta reiniciar el Explorador, o cambia solo? ¿Es igual en Windows 10? |
| `reg-5b2f19fafab8081a` | Usar el modo oscuro en las aplicaciones | reiniciar_explorer | Configuración y el Explorador se ven oscuros | Microsoft no dice qué número es oscuro: confirmar que es 0. ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-1d9068da230966b9` | Desactivar las transparencias | reiniciar_explorer | Barra de tareas e Inicio con fondo sólido | ¿Hace falta reiniciar el Explorador, o cambia solo? |
| `reg-85dc7e1b8cc9d506` | Usar el modo oscuro en Windows | reiniciar_explorer | La barra de tareas e Inicio se ven oscuros | Lo mismo: confirmar que 0 es oscuro. ¿Hace falta reiniciar el Explorador, o cambia solo? |

## En conjunto

- Los 25 átomos que no chocan entre sí, en un solo plan: un solo pedido al final (`cerrar_sesion`) y una sola reversión.
- Desde un valor de búsqueda distinto de 0 y de 1, aplicar `c808cf36` y, en otra sesión, `751ca6fd`: al revertir solo la primera se pide confirmación.
- Compatibilidad: 21 átomos no tienen build mínimo con evidencia y ninguno tiene edición ni arquitectura. Donde un valor no tenga
  efecto, anotar edición y build: es el dato que falta para ocultarlo.
