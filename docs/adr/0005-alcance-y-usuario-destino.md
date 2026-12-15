# 0005. Alcance, usuario destino y elevación

Estado: aceptado (A1), reescrito en T-004 por P-13, D-07, H-02 y N-06.

## Contexto
El programa pide administrador al abrir y no tiene otro modo (P-13). Si un usuario estándar eleva con
las credenciales de otra cuenta, la HKCU del proceso es la de quien administra, no la de quien pidió el
cambio (RF-05). La versión anterior usaba `alcance` para decidir permisos, y eso fallaba: las ramas de
directivas de HKCU no las puede escribir un usuario estándar (H-02).

## Decisión
**Dos preguntas, dos campos.**
- `alcance` ∈ {usuario, sistema}: **a quién afecta** (D-07). Sirve para agrupar y explicar. No decide
  permisos ni el lugar donde se escribe, y el filtro no oculta nada por alcance.
- `objetivo.colmena` (en el átomo) y `objetivo_resuelto.destino` (en el respaldo): **dónde se escribe**.

| `objetivo.colmena` | Alcance | Se escribe en | `destino` |
|---|---|---|---|
| HKCU, también bajo `Policies` | usuario | `HKU\<SID del usuario destino>` | `usuario` |
| HKLM | sistema | HKLM, en la vista del átomo | `maquina` |
| HKU (`.DEFAULT`, `S-1-5-19`, `S-1-5-20`) | sistema | esa ruta | `maquina` |
| — (reservado para P-11) | — | `NTUSER.DAT` del perfil Default | `perfil_default` |

El esquema comprueba que el alcance coincide con el objetivo (reglas R-ALC-*). En los tipos
provisionales: appx desinstalar con ámbito usuario y archivo bajo `%USERPROFILE%`, `%LOCALAPPDATA%`,
`%APPDATA%` o `%TEMP%` son `usuario`; `comando` lo declara quien lo escribe; el resto es `sistema`.

**Usuario destino**: quien abrió el programa.
1. El lanzador guarda el SID de la cuenta que lo abrió **antes** de elevar y lo pasa a la instancia
   elevada (`-UsuarioDestinoSid S-1-5-21-…` en PS, `--usuario-destino S-1-5-21-…` en C#).
2. Si el argumento falta (se abrió ya elevado), es el usuario de la sesión de Windows en la que corre
   el proceso (`WTSQuerySessionInformation`, usuario y dominio).
3. Si tampoco se puede saber, queda **desconocido**: los átomos de usuario se ocultan con
   `USUARIO_DESTINO` y el respaldo omite `usuario_destino`. Nunca se usa la HKCU del proceso elevado.

El SID tiene que ser de una cuenta con entrada en
`HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList`. Si no, también es desconocido.

**Resolución.**
- `HKCU\<ruta>` → `HKU\<SID>\<ruta>`, siempre, incluso si la cuenta del proceso es la misma. Si la
  colmena no está cargada, **en 1.0.0 siempre falla**: la detección da `desconocido` y aplicar o revertir
  da `omitido` con `COLMENA_NO_CARGADA`. El motor no la carga ni escribe en otra (N-06). Al aplicar no
  pasa, porque quien abrió el programa la tiene cargada; puede pasar al revertir un respaldo de otra
  persona, que se resuelve cuando esa persona inicia sesión. Cargarla se puede agregar después, y habría
  que cargar dos archivos: `HKU\<SID>\Software\Classes` es un enlace a `HKU\<SID>_Classes`, que vive
  en UsrClass.dat.
- `%USERPROFILE%` = `ProfileImagePath` de ese SID; `%LOCALAPPDATA%`, `%APPDATA%` y `%TEMP%` salen de
  `User Shell Folders` y `Environment` de su colmena.

**Perfil Default (P-11), reservado.** `destino: perfil_default` no lleva `colmena` ni `sid`, y la ruta
es relativa a la raíz de NTUSER.DAT. No es `HKU\.DEFAULT`, que es la cuenta LocalSystem. El átomo no
cambia: será una opción de la sesión. Ningún motor lo escribe en la versión 1.0.0.

## Alternativas
- **Propuesta de R para H-02**: clasificar HKCU\…\Policies como `sistema`. Descartado: con el programa
  siempre elevado el problema de permisos desaparece, y el cambio afecta a una sola persona.
- Guardar el lugar donde se escribe también en el átomo: sale siempre de `objetivo.colmena`.
- `alcance_regla` en el átomo: lo fija el objetivo y el esquema ya lo comprueba (S-02).

## Consecuencias
- Los motores no necesitan dos caminos de permisos ni explicar qué falta por no ser administrador.
- Un `comando` de alcance usuario no se puede dirigir a otra cuenta: si el usuario destino no es la
  cuenta del proceso, el filtro lo oculta con `USUARIO_DESTINO`.
