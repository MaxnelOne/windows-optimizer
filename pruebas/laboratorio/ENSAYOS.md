# Ensayos de escritura en la VM (T-009a)

Contrato 1.0.0, commit `c8e4461`. VM: Windows Sandbox, Windows 11 Enterprise 26100.10251, PowerShell
5.1.26100.10248, administrador elevado, sin red. Cada ensayo hace el cambio, lo revierte y compara.

## Resumen

| # | Ensayo | Resultado | Casos |
|---|---|---|---|
| 1 | Valores en crudo | funciona, **con un cuidado al escribir** (H1) | 8/8 |
| 2 | `HKU\<SID>` de otra cuenta | funciona; el pedido de administrador no se puede probar | 12/12 |
| 3 | Claves enteras | funciona, **si se borra sin seguir enlaces y se comprueba el hash** (H2, H3) | 16/16 |
| 4 | Enlaces de registro | funciona en las 25 combinaciones | 27/27 |
| 5 | Carpeta de respaldos | funciona; un usuario común puede bloquear el programa (H5) | 22/22 |
| 6 | Disco casi lleno | funciona; **después de aplicar con lo justo no se puede revertir** (H4) | 21/21 |
| 7 | Proceso cortado en cada paso | funciona | 46/46 |
| 7b | Corte de luz real | **no se puede probar** en Sandbox: la VM se destruye | — |
| 8 | Privilegio de copia de seguridad (X-01) | funciona; no se puede probar con Defender activo | 3/3 |

Para repetirlos (unos 9 minutos), desde la raíz del repo:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\laboratorio\ensayos\todos.ps1 -Incluir pruebas\laboratorio\ensayos,pruebas\vectores\contrato -TiempoLimite 1800
```

Con `-Argumentos "-Cuales 3,4"` corren solo esos. El detalle queda en `resultados\...\salida\`: un archivo por
ensayo, y en `*.medidas.json` lo que puede variar de una corrida a otra.

## Comprobaciones

| Qué | Resultado |
|---|---|
| Dos corridas completas seguidas, cada una en una VM nueva | `resultado.json` idéntico byte a byte (`a4e284a3…`), 155/155 casos; 518 y 528 s |
| El control en la PC | se niega en 48/48 procesos: 16 casos en PowerShell 5.1, 5.1 de 32 bits y 7 |
| El control en la VM | deja pasar 6/6: 3 cuentas en 5.1 y 5.1 de 32 bits. PowerShell 7 en la VM: sin probar, falta el paquete |
| Códigos de salida del lanzador | 11/11, más "ocupado" y `-Limpiar` después de matar el lanzador |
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

### H4. Si se aplica con el espacio justo, la reversión no empieza · para A
La cuenta `3 × maximo + 16 MiB` alcanza de sobra para aplicar: con 20 cambios se usaron 0,2 MiB de los 16,5 pedidos,
sin tocar el margen. Pero para revertir se piden otra vez los mismos bytes, y el respaldo ya guardado ocupa una
parte. Aplicando con lo justo, revertir enseguida da "no empezó: falta lugar"; liberando lo que ocupó el
respaldo, revierte bien. Según D-10 es correcto, pero deja a la persona con los cambios puestos y sin poder
sacarlos. **Propuesta:** al aplicar, pedir también el tamaño del respaldo, o al revertir no contar el archivo
que ya existe.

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
- Al aplicar, 29 cortes: en los 6 anteriores al primer reemplazo no hay respaldo ni cambios; en los otros 23 el
  respaldo está entero y al revertir vuelve idéntico.
- Al revertir, 16 cortes: repetir la reversión vuelve idéntico en los 16.
- 25 cortes al azar durante reemplazos continuos: 25 respaldos enteros.

Qué queda en la carpeta, para los puntos 7 y 8 de la revisión de T-004:

| Corte | Archivos que quedan | `estado` |
|---|---|---|
| preparando, antes del primer reemplazo | nada, `reserva.bin`, o `reserva.bin` y el temporal | sin respaldo: no se tocó nada |
| aplicando | `reserva.bin`, respaldo, a veces el temporal | `en_curso` |
| entre cerrar el respaldo y borrar la reserva | `reserva.bin` y respaldo | `completo` |
| revirtiendo | `reserva.bin`, respaldo, a veces el temporal | **`completo`**: nada dice que hubo un corte |

**Propuesta para A:** al abrir, con el mutex tomado, borrar las carpetas sin `respaldo.json` y, en las demás, cualquier
`reserva.bin` y temporal, sea cual sea el `estado`.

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
