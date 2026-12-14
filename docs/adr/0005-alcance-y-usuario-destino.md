# 0005. Alcance usuario/sistema, regla que lo deriva y usuario destino (HKU\<SID>)

Estado: aceptado (fase A1).

## Contexto
El programa corre sin administrador y muestra solo lo que se puede aplicar así; una opción relanza
elevado para mostrar el resto. Cuando un usuario estándar eleva con las credenciales de otra cuenta
(UAC "por encima del hombro"), la HKCU del proceso elevado es la del administrador, no la del
usuario que pidió el cambio.

## Decisión
**alcance** ∈ {usuario, sistema}, derivado por una regla cuyo id queda en `alcance_regla`. El
esquema comprueba que el par alcance/regla es coherente con el objetivo:

| Regla | Cuándo | Alcance |
|---|---|---|
| ALC-REG-HKCU | registro en HKCU | usuario |
| ALC-REG-MAQUINA | registro en HKLM o HKU | sistema |
| ALC-APPX-USUARIO | appx desinstalar con ámbito usuario | usuario |
| ALC-APPX-MAQUINA | appx todos_usuarios o imagen | sistema |
| ALC-ARCHIVO-PERFIL | archivo con ruta que empieza en %USERPROFILE%, %LOCALAPPDATA%, %APPDATA% o %TEMP% | usuario |
| ALC-ARCHIVO-MAQUINA | cualquier otra ruta | sistema |
| ALC-TIPO-SISTEMA | servicio, tarea_programada, caracteristica_opcional, capacidad, hosts, firewall, dns, defender, energia, arranque_bcd | sistema |
| ALC-MANUAL | comando (opaco): lo declara una persona | cualquiera |

**Usuario destino**: el usuario cuyo perfil reciben los átomos de alcance usuario.
- Proceso sin elevar: el usuario del proceso.
- Relanzamiento elevado: la instancia sin elevar pasa su SID como argumento
  (`-UsuarioDestinoSid S-1-5-21-…` en PS, `--usuario-destino S-1-5-21-…` en C#). La instancia
  elevada nunca usa su propia HKCU para átomos de usuario.
- `HKCU\<ruta>` se resuelve como `HKU\<SID>\<ruta>`. Si la colmena del usuario no está cargada
  (sesión cerrada), el motor puede cargar su NTUSER.DAT o fallar con `COLMENA_NO_CARGADA`; nunca
  escribe en otra colmena.
- Las variables de perfil se resuelven contra el usuario destino: `%USERPROFILE%` =
  `ProfileImagePath` de `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\<SID>`;
  `%LOCALAPPDATA%`, `%APPDATA%` y `%TEMP%` desde `HKU\<SID>\…\User Shell Folders` y
  `HKU\<SID>\Environment`, expandidos con ese `%USERPROFILE%`.
- appx de usuario aplicado desde un proceso elevado usa el SID destino (`-User`).
- El respaldo guarda el SID destino y la colmena real (`HKU` + `sid`), así se restaura igual con
  cualquier motor.

Filtro por elevación: sin elevar se muestran solo átomos `usuario`; elevado, todos.

## Alternativas
- Deducir el alcance en cada motor: dos implementaciones de la misma regla. Descartado; el catálogo
  trae el resultado y el esquema lo verifica.
- Usar la HKCU del proceso elevado: aplica los cambios a la cuenta equivocada. Descartado.

## Consecuencias
- `energia` y `tarea_programada` quedan como sistema aunque algunas tareas o índices de energía se
  puedan tocar sin elevar; lo confirma o corrige el laboratorio (sesión D). Ver preguntas abiertas.
- Un átomo opaco de usuario no se puede redirigir a otro SID: el motor PS lo ejecuta solo si el
  usuario destino es el usuario del proceso; si no, lo omite con `USUARIO_DESTINO_DISTINTO`.
