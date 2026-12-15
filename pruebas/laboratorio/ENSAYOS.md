# Ensayos de escritura en la VM (T-009a, corregidos con T-010)

Contrato 1.0.0, commit `c8e4461`. VM: Windows Sandbox, Windows 11 Enterprise 26100.10251, PowerShell
5.1.26100.10248 y 7.7.1, administrador elevado, sin red. Cada ensayo hace el cambio, lo revierte y compara.

## Resumen

| # | Ensayo | Resultado | Casos |
|---|---|---|---|
| 1 | Valores en crudo | funciona, **con un cuidado al escribir** (H1) | 8/8 |
| 2 | `HKU\<SID>` de otra cuenta | funciona; el pedido de administrador no se puede probar | 12/12 |
| 3 | Claves enteras | funciona, **si se borra sin seguir enlaces y se comprueba el hash** (H2, H3) | 16/16 |
| 4 | Enlaces de registro | funciona en las 25 combinaciones | 27/27 |
| 5 | Carpeta de respaldos | funciona; un usuario común puede bloquear el programa (H5) | 22/22 |
| 6 | Disco casi lleno | funciona; con la cuenta de D-15, lo aplicado con lo justo se puede revertir enseguida (H4) | 23/23 |
| 7 | Proceso cortado en cada paso, y qué se hace al abrir | funciona | 71/71 |
| 7b | Corte de luz real | **no se puede probar** en Sandbox: la VM se destruye | — |
| 8 | Privilegio de copia de seguridad (X-01) | funciona; no se puede probar con Defender activo | 3/3 |

Para repetirlos (unos 10 minutos), desde la raíz del repo:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\laboratorio\ensayos\todos.ps1 -Incluir pruebas\laboratorio\ensayos,pruebas\vectores\contrato -TiempoLimite 1800
```

Termina con 0 solo si cada ensayo corrió todos los casos que declara y todos dieron bien. Con `-Argumentos "-Cuales 3,4"` corren solo esos. El detalle queda en `resultados\...\salida\`: un archivo por
ensayo, y en `*.medidas.json` lo que puede variar de una corrida a otra.

## Comprobaciones

| Qué | Resultado |
|---|---|
| Última corrida completa, con los 7 casos agregados por N-01 | 182/182 casos, 592 s (`010e3775…`). El ensayo 7, el único que cambió, dio igual en dos corridas |
| Los 8 ensayos en PowerShell 5.1 y en 7.7.1 | 182/182 en cada uno (5.1 `010e3775…`, 728 s; 7 `39c8a5ea…`, 466 s). De 246 casos y datos, 244 iguales; los otros 2 son los bytes que pide el ensayo 6 (H7) |
| Antes de N-01, dos corridas completas seguidas, cada una en una VM nueva | `resultado.json` idéntico byte a byte (`30dbe2c4…`), 175/175 casos; 573 y 569 s |
| El control en la PC | se niega en 48/48 procesos: 16 casos en PowerShell 5.1, 5.1 de 32 bits y 7 |
| El control en la VM | deja pasar 6/6: 3 cuentas en 5.1 y 5.1 de 32 bits. Con `-PowerShell7`, 9/9: suma las 3 cuentas en 7 |
| Códigos de salida del lanzador | 14/14, incluido PowerShell 7, más "ocupado" y `-Limpiar` después de matar el lanzador |
| Fallos provocados (`fallos-provocados.ps1`) | 21/21 en 5.1 y en 7: ensayos con casos fallados, faltantes o cortados, Pester que no corre y un adaptador de red simulado nunca dan `ok` |
| La PC, antes y después (`foto-pc.ps1`) | 0 nombres con la marca de los ensayos en el registro legible; 0 cambios en ProgramData, cuentas, tareas, características, inicio, entorno y UAC |
| Servicios de la PC | 2 cambios ajenos: `WUDFWpdMtp` nuevo y `StiSvc` en automático. Los hizo Windows a las 05:01:59 al conectar un celular por USB (`setupapi.dev.log` y eventos 7045 y 7040) |
| VM abiertas al terminar | 0 |

La foto se sacó sin elevar: no ve las claves que una cuenta común no puede leer.

## Lo que hay que cambiar o precisar

Ningún ensayo contradice los esquemas congelados. H4 sí contradice una cuenta del ADR 0007. El resto son
precisiones que el contrato no dice y que, sin escribirlas, llevan a un motor a fallar.

### H1. Windows agrega un nulo final al escribir ciertos textos · para B y A
`RegSetValueExW` mira **los dos bytes que siguen en memoria** a los datos. Si el tipo es texto (1 o 2), el valor no
termina en nulo y lo que sigue son ceros, guarda también ese nulo:

| Lo que sigue en memoria | Valores que no vuelven idénticos, de 33 |
|---|---|
| `00 00` | 2: texto sin nulo final, tipo 1 y tipo 2 |
| un `byte[]` común de .NET | los mismos 2 |
| `ff ff` | **0** |

No da error. R contó 56 valores de texto sin nulo final en la PC del usuario, así que pasa en equipos reales.
**Qué hacer:** reservar memoria propia con dos bytes `ff` después de los datos y pasar ese puntero
(`EscribirValor`, en `ensayos/nativo.cs`). Con eso vuelven los 33, incluidos los 29 de `codificacion.json`.
Leer con `RegQueryValueExW` devuelve siempre los bytes reales: coincide con preguntarle al núcleo.

### H2. Borrar un árbol con las funciones comunes destruye el destino de los enlaces · para B y A
Con un enlace adentro de la clave que se borra:

| Función | Enlace | Destino |
|---|---|---|
| `RegDeleteTreeW`, `.NET DeleteSubKeyTree`, `Remove-Item -Recurse`, `reg delete` | sigue | **pierde datos** |
| `RegDeleteKeyExW` sobre el enlace | sigue | **se borra** |
| abrir con `REG_OPTION_OPEN_LINK` y `NtDeleteKey` | se borra | no cambia |

`RegDeleteKeyExW` además devuelve 0. **Qué hacer:** el motor borra claves solo de la tercera forma, nivel por
nivel. Vale también para las claves vacías que se limpian al revertir, que ya están en el contrato congelado.

### H3. Windows repone una copia dañada sin avisar · para A (`eliminar_clave`, provisional)
`RegRestoreKeyW` con un archivo cortado devuelve 0 y **reemplaza la clave** por lo que haya podido leer. Con un byte
cambiado, también 0. **Qué hacer:** guardar el hash de cada copia y comprobarlo antes de borrar la clave y antes de
reponerla. El ADR 0007 ya prevé "ruta y hash"; tiene que ser obligatorio.

### H4. Si se aplicaba con el espacio justo, la reversión no empezaba · resuelto con D-15
La cuenta anterior, `3 × maximo + 16 MiB`, alcanzaba de sobra para aplicar, pero para revertir se piden otra vez esos
bytes y el respaldo ya guardado ocupa una parte: la persona quedaba con los cambios puestos y sin poder sacarlos.

Con la cuenta nueva (ADR 0007, D-15), medido con 20 cambios:

| | Bytes |
|---|--:|
| cuenta anterior | 17.302.759: ahora no aplica |
| cuenta de D-15 | 34.757.476: aplica y revierte enseguida, sin liberar nada |
| mínimo libre al aplicar | 34.562.048 |
| mínimo libre al revertir | 34.557.952 |

Los dos márgenes de 16 MiB quedan sin tocar. La cuenta del ensayo da lo mismo que el vector `aplicar-alcanza-justo`
(33.710.920).

### H5. Un usuario común puede impedir que el programa aplique · decisión de A y del usuario
Cualquier cuenta puede crear antes `%ProgramData%\OptimizerRebuild`, como carpeta, enlace o archivo. El motor la
rechaza bien en los 5 casos probados y no pierde nada, pero no aplica hasta que alguien la borre. Lo mismo con
el mutex: si una cuenta común crea `Global\OptimizerRebuild-Sesion` primero, al administrador le da acceso
denegado, que el contrato trata como "ocupado". No es una fuga ni una elevación. **Propuesta:** que el mensaje
diga qué carpeta borrar.

### H6. Precisiones menores · para A y B
- **Más de 32 niveles.** Abrir o crear de una vez una ruta de 33 niveles da error 87. Bajando de a tramos, se
  respaldaron y repusieron claves de 400 niveles.
- **Permisos idénticos.** Al reponerlos con `RegSetKeySecurity` hay que pedir que se conserve la marca de
  "heredados" (bits `AUTO_INHERIT_REQ`), y no tocar la auditoría si la clave no tenía; si no, queda una lista
  nula que antes no estaba.
- **Enlace volátil.** Se crea, pero leyéndolo no se distingue de uno permanente: se recrearía permanente.
- **Subclaves volátiles.** No entran en la copia y no vuelven. El resto vuelve idéntico.
- **Dos copias de la misma clave** no son iguales byte a byte: no sirve comparar sus hashes para saber si cambió.
- **El mutex no siempre avisa del corte.** Si el proceso muere y nadie más lo tenía abierto, Windows lo borra y el
  siguiente lo crea de nuevo, sin "abandonado". Hay que buscar un respaldo `en_curso` **siempre** al abrir.

### H7. PowerShell 5.1 y 7 · para B
Corregido el ensayo, los 8 terminan igual en los dos. Diferencias encontradas en el camino:

| Qué | 5.1 | 7.7.1 | Qué hacer |
|---|---|---|---|
| `'[]' \| ConvertFrom-Json` | lista vacía | **`$null`**, igual que un archivo vacío | mirar el texto antes. Con la regla anterior, en 7 el ensayo **borraba** una carpeta que había que saltear |
| `[IO.Directory]::GetAccessControl` y `SetAccessControl` | existen | **no existen** | leer con `New-Object Security.AccessControl.DirectorySecurity(ruta, secciones)`; escribir con `[IO.FileSystemAclExtensions]` en 7 |
| `ConvertTo-Json` | más espacios | más compacto: 20 cambios piden 34.738.660 bytes en vez de 34.757.476 | no comparar entre motores el texto que arma; el contrato pide la forma canónica |
| adaptadores de red según .NET | 0 | 4 ocultos de Windows, sin equipo detrás, MAC ni IP | no es una red: `humo.ps1` no los cuenta |

Un `catch` que anota "no se pudo" esconde el segundo caso: un método que no existe parece un permiso negado. Pester 3.4.0 corre
en 7 con las pruebas de este laboratorio.

## Detalle

### 1. Valores en crudo
Los 29 casos de `codificacion.json` y 4 propios (128 KiB, tipo 6 fuera de lugar, texto tipo 2 sin nulo, texto de 1
byte), en HKU y en HKLM: 33/33 vuelven idénticos en cada una, con el cuidado de H1. Nombres de valor vacío, con
barra, con UTF-16 inválido y de 16.383 caracteres: bien. De 16.384: error 87.

### 2. `HKU\<SID>` de otra cuenta
Una cuenta estándar con sesión abierta y otra, administradora, elevada:
- la administradora escribe en `Software`, `Software\Policies` y `...\CurrentVersion\Policies` de la otra; la
  persona ve los 3 cambios en su HKCU; en la colmena de la administradora no queda nada; al revertir, los
  permisos y las subclaves de las claves madre son los mismos;
- la persona no puede modificar las dos ramas de directivas, como decía H-02;
- sin la colmena cargada, abrir da error 2 y crear da 87, y no aparece un `HKU\<SID>` falso;
- la colmena seguía cargada 20 segundos después de cerrar la sesión: que esté cargada no prueba que la persona
  siga conectada;
- en una sesión sin escritorio, `WTSQuerySessionInformation` da vacío: usuario destino desconocido.

**No se pudo probar:** el cartel de UAC, que el lanzador conserve el SID a través de él, ni rechazarlo. La VM trae UAC
apagado (`EnableLUA` = 0), cambiarlo exige reiniciar, y Sandbox no reinicia.

### 3. Claves enteras
`RegSaveKeyExW`, borrar, crear vacía, `RegRestoreKeyW`. La comparación incluye clase, dueño, permisos, auditoría, tipo
y bytes. Idéntica en los 8 casos de ida y vuelta simples: HKLM\SOFTWARE, HKLM\SYSTEM y HKU con 30 niveles, permisos
propios, heredados, con negación y solo para SYSTEM, tipos 9 y 4294967295; clave raíz con dueño propio; formato 1;
100 y 400 niveles; y un enlace adentro.
- Con otro programa que tiene abierta la clave o una subclave: idéntica en los 2 casos, **borrando primero**.
  Reponer encima sin borrar da error 5, y con `REG_FORCE_RESTORE` funciona.
- Sin activar el privilegio: error 1314. Guardar sobre un archivo que existe: 183.

### 4. Enlaces
25 combinaciones entre HKLM\SOFTWARE, HKLM\SYSTEM, `HKU\<SID>`, `HKU\<SID>_Classes` y `HKU\.DEFAULT`. **Windows deja
borrar y recrear las 25**, con el enlace idéntico y el destino intacto. Ningún caso queda irreversible por P-16.

Lo que Windows no deja es **seguir** 10 de esas 25 (error 5):
- de `HKU\<SID>` o su `_Classes` hacia HKLM o `.DEFAULT` (6);
- de `HKU\.DEFAULT` hacia cualquier otra colmena (4).

También vuelven idénticos un enlace cuyo destino no existe y el `Software\Classes` real de una cuenta.

### 5. Carpeta de respaldos
- Creada con los permisos del ADR en un solo paso (`CreateDirectoryW` con descriptor): quedan tal cual.
- Una cuenta estándar no pudo hacer ninguna de 8 cosas: listar, leer, escribir, crear, borrar, renombrar
  `respaldos`, renombrar `OptimizerRebuild` ni cambiar permisos.
- Los 7 casos de `raiz-respaldos.json`, con carpetas reales: 7/7.
- Si un usuario común la crea antes: rechazada en los 5 casos, también si copia los permisos exactos, porque el dueño
  es él. No puede poner de dueño a Administradores.
- Cambiar la variable `ProgramData` no cambia lo que devuelve la API.

### 6. Disco casi lleno
Volumen virtual NTFS de 128 MiB dentro de la VM, con 20 cambios de registro reales:
- con los bytes justos de D-15: aplica y revierte enseguida, idéntico; con los de la cuenta anterior, no aplica;
- faltan 8 KiB: no aplica, y no cambian ni el registro ni el disco;
- se llena en 4 momentos de la preparación: no aplica y borra lo escrito;
- se llena en el cambio 10: se frena, anota usando la reserva y deja 10 aplicados y 10 omitidos; con el disco lleno
  la reversión no empieza; con lugar, revierte idéntico;
- alguien ocupa también lo que liberó la reserva: queda entero el respaldo anterior, y al volver a abrir se
  recupera y revierte idéntico;
- el lugar de la reserva queda disponible enseguida: 20 de 20;
- en una carpeta comprimida, 1 MiB de ceros ocupa 0 bytes y 1 MiB al azar ocupa 1 MiB, como supone el ADR.

### 7. Proceso cortado
Se mata el proceso parado en el paso exacto y después se abre otra vez.
- Al aplicar, 30 cortes. En los 4 anteriores a tener el temporal entero se borra la carpeta: no se había tocado nada. En los
  3 con el temporal entero y sin `respaldo.json`, el temporal pasa a ser el respaldo. En los otros 23 el respaldo está
  entero. Los 30 terminan idénticos al principio.
- Al revertir, 16 cortes: repetir la reversión vuelve idéntico en los 16.
- 25 cortes al azar durante reemplazos continuos: 25 respaldos enteros.

Qué queda en la carpeta, para los puntos 7 y 8 de la revisión de T-004:

| Corte | Archivos que quedan | `estado` |
|---|---|---|
| preparando, antes de terminar el temporal | nada, `reserva.bin`, o `reserva.bin` y el temporal cortado | sin respaldo: no se tocó nada |
| preparando, con el temporal entero | `reserva.bin` y el temporal | `en_curso` |
| aplicando | `reserva.bin`, respaldo, a veces el temporal | `en_curso` |
| entre cerrar el respaldo y borrar la reserva | `reserva.bin` y respaldo | `completo` |
| revirtiendo | `reserva.bin`, respaldo, a veces el temporal | **`completo`**: nada dice que hubo un corte |

**Al abrir** se probó la regla del ADR 0007 con M-05 y M-06. Un corte de luz que pierde el cambio de nombre no se puede
provocar, así que se armó a mano cómo quedaría la carpeta, después de un corte real del proceso:

| `respaldo.json` | Temporal | Qué se hace | Casos |
|---|---|---|--:|
| falta | entero, `en_curso`, con cambios ya hechos | se recupera y revierte idéntico; un archivo ajeno no se toca | 3 |
| falta | entero, **`completo`** (M-06) | se recupera, sigue `completo` y revierte idéntico | 2 |
| falta | bloqueado, sin permiso de lectura o de una versión más nueva (M-05) | se saltea y no se borra nada | 3 |
| falta | cortado, de 0 bytes o lleno de ceros | se borra la carpeta | 3 |
| falta | cortado, y hay un archivo ajeno | se saltea y no se borra nada | 1 |
| falta | JSON completo que no es un respaldo: `null`, `[]` o `{}` (N-01) | se saltea y no se borra nada | 3 |
| dañado, bloqueado o con el texto `null` | entero o ninguno | se saltea y no se borra ni se repara nada | 3 |
| la carpeta no se puede listar | cortado o ninguno | se saltea y no se borra nada | 2 |

En los 4 casos de bloqueo o permiso que tenían un respaldo entero, cuando se puede leer otra vez, se recupera y revierte idéntico. Abrir no
tocó el registro en ninguno de los 20.

**Cuidados para B:**
- `File.Exists` puede decir que no por falta de permiso: hay que mirar la lista de la carpeta (ADR 0007).
- `ConvertFrom-Json` da `$null` con un archivo vacío, que está cortado, y con el texto `null`, que es un JSON completo e
  ilegible; en PowerShell 7, también con `[]`. Hay que mirar antes si el texto está vacío (H7).
- El ensayo apaga `SeBackupPrivilege` en los 2 casos de la carpeta que no se puede listar, para probar como un programa común.
  Con el privilegio activado no se midió.

Matar el proceso no prueba un corte de luz: lo que ya recibió Windows se termina de escribir. El volcado y el reemplazo
están, pero su efecto ante un corte real queda **no probado**. Haría falta Hyper-V.

### 8. X-01
De unas 303.000 claves, a un administrador elevado se le niegan 428. Con `SeBackupPrivilege` activado y
`REG_OPTION_BACKUP_RESTORE` **se abren las 428**, sin errores adentro. Con el privilegio apagado, la misma
apertura da error 5. Casi todas son de controladores y dispositivos (`DriverDatabase`, `Control`, `Enum`).

**Para Defender no está resuelto:** ninguna de las 428 es suya. En la VM Defender está apagado y su controlador,
`WdFilter`, no está cargado, así que no hay protección que probar.

El mismo privilegio abre `SAM` y `SECURITY`, que tienen secretos del equipo. Si A adopta este camino, conviene
limitarlo a las rutas del catálogo.
