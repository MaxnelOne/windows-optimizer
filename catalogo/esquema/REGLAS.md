# Reglas del contrato

Generado por `python -I pruebas/esquema/correr.py --escribir`. No editar a mano.

Cada regla tiene id estable. Las de esquema están en la anotación `x-regla` del subesquema;
las semánticas, en `herramientas/contrato/semantica.py`. Cada una tiene al menos un caso inválido
en `pruebas/esquema/invalidos/`.

| Regla | Dónde | Qué exige |
|---|---|---|
| R-AGR-CARACTERISTICA | esquema `agrupacion` | Una característica agrupa átomos que el usuario aplica juntos. |
| R-AGR-ESTRUCTURA | esquema `agrupacion` | Documento de agrupación: temas y características. |
| R-AGR-ID-UNICO | semántica | Ids de temas y de características únicos. |
| R-AGR-REF-ATOMO | semántica | Los átomos de una característica existen en el catálogo. |
| R-AGR-REF-TEMA | semántica | El tema de una característica y el padre de un tema existen. |
| R-AGR-TEMA | esquema `agrupacion` | Un tema es una sección de la interfaz. |
| R-ALC-APPX | esquema `atomo` | Desinstalar para el usuario destino es alcance usuario; todo lo demás es sistema. |
| R-ALC-ARCHIVO | esquema `atomo` | Rutas bajo el perfil del usuario (USERPROFILE, LOCALAPPDATA, APPDATA, TEMP): alcance usuario; cualquier otra: sistema. |
| R-ALC-MANUAL | esquema `atomo` | El alcance de un átomo opaco lo declara una persona: ALC-MANUAL si y solo si tipo comando. |
| R-ALC-REG-HKCU | esquema `atomo` | Registro en HKCU: alcance usuario. |
| R-ALC-REG-MAQUINA | esquema `atomo` | Registro en HKLM o HKU: alcance sistema. |
| R-ALC-REGLA-VALOR | esquema `atomo` | Regla que derivó el alcance (tabla en ADR 0005). |
| R-ALC-TIPO-SISTEMA | esquema `atomo` | Tipos que siempre tocan configuración de máquina. |
| R-ALC-VALOR | esquema `atomo` | Solo dos alcances. |
| R-APX-ACCION | esquema `atomo` | Acciones de appx. |
| R-APX-AMBITO | esquema `atomo` | desaprovisionar actúa sobre la imagen; desinstalar sobre usuario o todos_usuarios. |
| R-APX-OBJETIVO | esquema `atomo` | Objetivo de un átomo appx. |
| R-ATO-ESTRUCTURA | esquema `atomo` | Campos obligatorios del átomo y prohibición de campos desconocidos. |
| R-ATO-TIPO | esquema `comun` | Lista cerrada de tipos de átomo; agregar uno es un cambio MENOR del esquema (ADR 0004). |
| R-BCD-ACCION | esquema `atomo` | Acciones de BCD. |
| R-BCD-OBJETIVO | esquema `atomo` | Objetivo de BCD: entrada conocida y nombre de elemento de bcdedit en minúscula. |
| R-BCD-VALOR | esquema `atomo` | establecer lleva el valor textual; eliminar_valor no. |
| R-CAP-ACCION | esquema `atomo` | Acciones de capacidad. |
| R-CAP-NOMBRE | esquema `atomo` | Nombre completo de capacidad: cinco partes separadas por ~ con versión al final. |
| R-CMD-ACCION | esquema `atomo` | comando solo admite ejecutar. |
| R-CMD-OBJETIVO | esquema `atomo` | Objetivo de comando: solo el intérprete. |
| R-CMD-VALOR | esquema `atomo` | El código a ejecutar va en valor como cadena no vacía. |
| R-COM-ARBOL-REGISTRO | esquema `comun` | Copia de un subárbol de registro, recursiva, con valores codificados igual que en los átomos. |
| R-COM-CODIGO | esquema `comun` | Bloque de código opaco: intérprete más texto no vacío. |
| R-COM-COMMIT | esquema `comun` | Commit de git completo: 40 dígitos hex en minúscula. |
| R-COM-GUID | esquema `comun` | GUID normalizado: minúsculas, sin llaves. |
| R-COM-ID-SIMBOLICO | esquema `comun` | Ids de temas, características y proyectos: minúsculas, dígitos, guiones y puntos. |
| R-COM-INTERPRETE | esquema `comun` | Intérpretes admitidos para código opaco; solo lo ejecuta el motor PowerShell. |
| R-COM-IP | esquema `atomo` | Dirección IPv4 en decimal con puntos o IPv6 en hex minúscula. |
| R-COM-MOMENTO | esquema `comun` | Fecha y hora ISO 8601 en UTC con sufijo Z, sin fracción o con milisegundos. |
| R-COM-SEMVER | esquema `comun` | Una versión de esquema es MAYOR.MENOR.PARCHE sin prefijos ni sufijos. |
| R-COM-SHA256 | esquema `comun` | SHA-256 en hex minúscula. |
| R-COM-SID | esquema `comun` | SID de Windows en forma textual S-1-... |
| R-DEF-ACCION | esquema `atomo` | Acciones de defender. |
| R-DEF-OBJETIVO | esquema `atomo` | establecer_preferencia apunta a una preferencia de Set-MpPreference y lleva valor; las exclusiones apuntan a clase+elemento y no llevan valor. |
| R-DET-ESTRUCTURA | esquema `atomo` | consulta lleva código; los demás modos no. |
| R-DET-PORTABILIDAD | esquema `atomo` | Un átomo estructurado se detecta por derivación; uno opaco, por consulta. |
| R-DNS-ACCION | esquema `atomo` | Acciones de dns. |
| R-DNS-OBJETIVO | esquema `atomo` | Objetivo de dns: qué adaptadores y qué familia IP. |
| R-DNS-VALOR | esquema `atomo` | establecer_servidores lleva una lista no vacía de IPs; restablecer_automatico no lleva valor. |
| R-ED-FAMILIA | esquema `comun` | Familias de edición; la tabla EditionID -> familia está en catalogo/datos/ediciones.json. |
| R-EDT-ESTRUCTURA | esquema `ediciones` | Tabla EditionID -> familia. |
| R-EDT-FILA | esquema `ediciones` | Una fila de la tabla. |
| R-EDT-UNICO | semántica | Cada EditionID aparece una sola vez (sin distinguir mayúsculas). |
| R-EFE-DIRECTIVA | esquema `atomo` | Una clave de directiva declara quién la puede pisar; una que no lo es no declara nada. |
| R-EFE-ESTRUCTURA | esquema `atomo` | Efectos de aplicar el átomo. |
| R-EFE-POLICIES | semántica | Un átomo de registro bajo SOFTWARE\Policies o SOFTWARE\Microsoft\Windows\CurrentVersion\Policies (sin distinguir mayúsculas) tiene es_directiva true. |
| R-EFE-RIESGO | esquema `atomo` | Riesgo medio o alto exige motivo (clave de texto). |
| R-EST-ESTRUCTURA | esquema `atomo` | Detección y situación por defecto. |
| R-EVI-CODIGO-INFERIDO | esquema `comun` | Que un proyecto de debloat lo haga no prueba compatibilidad: codigo_proyecto da como máximo nivel inferido. |
| R-EVI-DESCONOCIDO | esquema `comun` | nivel desconocido si y solo si fuente ninguna. |
| R-EVI-ESTRUCTURA | esquema `comun` | Toda afirmación sobre requisitos o valores por defecto lleva fuente y nivel. |
| R-FIL-ACCION | esquema `atomo` | Acciones de archivo. |
| R-FIL-OBJETIVO | esquema `atomo` | Objetivo de un átomo de archivo: ruta absoluta con unidad o con variable de entorno en mayúsculas al principio; sin '..' ni barras normales. |
| R-FIL-PATRON | esquema `atomo` | patron y recursivo solo tienen sentido al vaciar una carpeta. |
| R-FIL-VALOR | esquema `atomo` | renombrar lleva el nombre nuevo (sin barras); las demás acciones no llevan valor. |
| R-FORMATO | semántica | Los archivos del catálogo están en forma canónica (canonico.archivo): mismo contenido, mismos bytes. |
| R-FWL-ACCION | esquema `atomo` | Acciones de firewall. |
| R-FWL-OBJETIVO | esquema `atomo` | Objetivo de firewall: nombre (Name, no DisplayName) de la regla. |
| R-FWL-REGLA | esquema `atomo` | Definición estructurada de una regla de firewall. |
| R-FWL-VALOR | esquema `atomo` | crear_regla lleva la definición de la regla; las demás acciones no llevan valor. |
| R-HST-ACCION | esquema `atomo` | Acciones de hosts. |
| R-HST-OBJETIVO | esquema `atomo` | Objetivo de hosts: un nombre de dominio en minúscula. |
| R-HST-VALOR | esquema `atomo` | agregar_entrada lleva la IP a la que se redirige; quitar_entrada no lleva valor. |
| R-I18N-ESPACIO | esquema `textos` | Las claves empiezan con el prefijo de su espacio. |
| R-I18N-ESTRUCTURA | esquema `textos` | Archivo de traducciones de un idioma. |
| R-I18N-FALTA | semántica | Toda clave de texto referenciada existe en el idioma base (es). |
| R-I18N-HUERFANA | semántica | Toda clave del espacio catalogo del idioma base la usa algún documento (0 claves huérfanas, RF-08). |
| R-I18N-TEXTO | esquema `textos` | Texto: cadena no vacía, u objeto con la variable que decide el plural y sus formas CLDR (other obligatoria). |
| R-ID-DERIVADO | semántica | El id de cada átomo es el que da idatomo.derivar_id (ADR 0003). |
| R-ID-FORMATO | esquema `comun` | El id es '<prefijo de tipo>-' más 16 dígitos hexadecimales en minúscula (ADR 0003). |
| R-ID-UNICO | semántica | No hay dos átomos con el mismo id. |
| R-LOTE-ESTRUCTURA | esquema `lote` | Archivo del catálogo con átomos de un tipo. |
| R-LOTE-TIPO | semántica | Todos los átomos de un lote son del tipo del lote. |
| R-NOMBRE-OBJETIVO | esquema `atomo` | Objetivo identificado solo por nombre. |
| R-OPT-ACCION | esquema `atomo` | Acciones de característica opcional. |
| R-ORDEN | semántica | Los arreglos que son conjuntos están ordenados (relaciones, incluye, pisable_por, procedencia, filas de tablas, átomos de un lote, características). |
| R-PORT-COMANDO | esquema `atomo` | comando es el único tipo opaco; todos los demás son estructurados. |
| R-PORT-VALOR | esquema `atomo` | Solo dos modos de portabilidad. |
| R-PRED | esquema `atomo` | Situación del átomo en un Windows recién instalado; desconocido exige evidencia desconocida y sin valor. |
| R-PRED-AUSENTE | esquema `atomo` | Un objetivo ausente no tiene valor por defecto. |
| R-PRED-DESCONOCIDO | esquema `atomo` | Un valor por defecto desconocido no afirma nada. |
| R-PROC-FUENTE | esquema `atomo` | Una fuente de proyecto lleva commit, línea, extractor y spdx; una manual no lleva commit, extractor ni spdx. |
| R-PROC-HONE | semántica | Un átomo cuya única procedencia es honectrl no entra al catálogo (reglas de licencias R8). |
| R-PROC-LINEAS | semántica | En procedencia.linea, desde <= hasta. |
| R-PROC-LISTA | esquema `atomo` | Al menos una fuente. |
| R-PROC-PROYECTO | semántica | procedencia.proyecto es 'manual' o un id de catalogo/datos/proyectos.json. |
| R-PROC-SIN-COPIA | esquema `atomo` | Nada copiado vive dentro de catalogo/ (reglas de licencias R7): en la versión 1 no hay clases *_copiado. |
| R-PRY-ESTRUCTURA | esquema `proyectos` | Lista de proyectos fuente. |
| R-PRY-FILA | esquema `proyectos` | Un proyecto fuente. |
| R-PRY-LICENCIAS | semántica | Los ids de proyecto son exactamente los de docs/licencias/fuentes.json (sesión E). |
| R-PRY-UNICO | semántica | Ids de proyecto únicos y distintos de 'manual'. |
| R-PWR-ACCION | esquema `atomo` | Acciones de energía. |
| R-PWR-OBJETIVO | esquema `atomo` | establecer_indice apunta a esquema+subgrupo+configuración+corriente y lleva un entero; activar_esquema apunta a un esquema y no lleva valor. |
| R-REG-ACCION | esquema `atomo` | Acciones de registro. |
| R-REG-NOMBRE | esquema `atomo` | Las acciones sobre valores llevan nombre; las acciones sobre claves no. |
| R-REG-OBJETIVO | esquema `atomo` | Objetivo de un átomo de registro. |
| R-REG-RUTA | esquema `atomo` | Ruta relativa a la colmena: segmentos no vacíos separados por una barra invertida, sin la colmena al principio. |
| R-REL-CICLO | semántica | Las dependencias no forman ciclos. |
| R-REL-DEP-CONFLICTO | semántica | Un átomo no depende de un átomo con el que está en conflicto. |
| R-REL-ESTRUCTURA | esquema `atomo` | Listas de ids sin repetir. |
| R-REL-EXISTE | semántica | Todo id de depende_de, conflictos y atomo_inverso existe en el catálogo. |
| R-REL-INVERSO | semántica | El atomo_inverso tiene la misma clave de objetivo que el átomo. |
| R-REL-MISMO-OBJETIVO | semántica | Dos átomos con la misma clave de objetivo y distinto id se declaran en conflicto. |
| R-REL-PROPIO | semántica | Un átomo no se referencia a sí mismo en relaciones ni como inverso. |
| R-REL-SIMETRIA | semántica | Si A está en conflicto con B, B está en conflicto con A. |
| R-REQ-ARQ | esquema `atomo` | Lista de arquitecturas, o ['*'] para todas. |
| R-REQ-ARQ-VALOR | esquema `comun` | Arquitectura del sistema operativo (no del proceso). |
| R-REQ-BUILD | esquema `atomo` | Builds mínimo y máximo inclusivos, enteros de CurrentBuildNumber, o null sin límite. |
| R-REQ-BUILD-RANGO | semántica | En requisitos.build, minimo <= maximo cuando ambos son números. |
| R-REQ-EDICIONES | esquema `atomo` | Lista de familias, o ['*'] para todas; '*' no se mezcla con familias. |
| R-REQ-ESTRUCTURA | esquema `atomo` | Ediciones, build y arquitecturas, cada uno con evidencia. |
| R-REV-ESTRATEGIA | esquema `atomo` | El motivo coincide con la estrategia y cada estrategia lleva su dato: atomo_inverso exige atomo_inverso, codigo exige codigo, y ninguno aparece de más. |
| R-REV-ESTRUCTURA | esquema `atomo` | Estructura de la reversión. |
| R-REV-MOTIVO | esquema `atomo` | Cada reversibilidad tiene su conjunto de motivos y de estrategias. |
| R-REV-PORTABILIDAD | esquema `atomo` | Un átomo opaco no puede restaurar estado previo (no se sabe qué tocó); uno estructurado no lleva código de reversión. |
| R-RSP-ENTRADA | esquema `respaldo` | Una entrada del registro de escritura anticipada. |
| R-RSP-ERROR | esquema `respaldo` | error si y solo si resultado fallido. |
| R-RSP-ESTRUCTURA | esquema `respaldo` | Documento respaldo.json de una sesión de aplicación. |
| R-RSP-HKU-SID | semántica | En un respaldo, objetivo_resuelto de registro con colmena HKU resuelta desde HKCU lleva sid igual al del usuario destino. |
| R-RSP-ID | esquema `respaldo` | UUID en minúscula. |
| R-RSP-OBJ-ARCHIVO | esquema `respaldo` | Archivo resuelto: ruta absoluta sin variables. |
| R-RSP-OBJ-REGISTRO | esquema `respaldo` | Registro resuelto: HKCU nunca aparece; HKU lleva sid. |
| R-RSP-PREVIO-APPX | esquema `respaldo` | Instalación y aprovisionamiento previos. |
| R-RSP-PREVIO-ARCHIVO | esquema `respaldo` | Existencia y copia opcional. |
| R-RSP-PREVIO-BCD | esquema `respaldo` | Valor previo del elemento BCD. |
| R-RSP-PREVIO-CAP | esquema `respaldo` | Estado previo de la capacidad. |
| R-RSP-PREVIO-COMANDO | esquema `respaldo` | Un comando opaco no captura estado. |
| R-RSP-PREVIO-DEFENDER | esquema `respaldo` | Valor previo de la preferencia o existencia de la exclusión. |
| R-RSP-PREVIO-DNS | esquema `respaldo` | Servidores previos por adaptador. |
| R-RSP-PREVIO-ENERGIA | esquema `respaldo` | Índice previo o esquema activo previo. |
| R-RSP-PREVIO-EXISTIA | esquema `respaldo` | Si no existía, no hay valor ni árbol. |
| R-RSP-PREVIO-FIREWALL | esquema `respaldo` | Existencia, habilitación y definición previa. |
| R-RSP-PREVIO-HOSTS | esquema `respaldo` | Líneas previas del dominio. |
| R-RSP-PREVIO-OPT | esquema `respaldo` | Estado DISM previo. |
| R-RSP-PREVIO-REGISTRO | esquema `respaldo` | Valor previo (acciones de valor) o subárbol previo (acciones de clave). |
| R-RSP-PREVIO-SERVICIO | esquema `respaldo` | Inicio y ejecución previos; para eliminar, la clave del servicio. |
| R-RSP-PREVIO-TAREA | esquema `respaldo` | Existencia, habilitación y XML para eliminar. |
| R-RSP-SECUENCIA | semántica | Las entradas de un respaldo tienen secuencia 1, 2, 3... sin huecos. |
| R-SVC-ACCION | esquema `atomo` | Acciones de servicio. |
| R-SVC-OBJETIVO | esquema `atomo` | Objetivo de un átomo de servicio. |
| R-SVC-VALOR | esquema `atomo` | establecer_inicio lleva un tipo de inicio; las demás acciones no llevan valor. |
| R-TSK-ACCION | esquema `atomo` | Acciones de tarea programada. |
| R-TSK-OBJETIVO | esquema `atomo` | Objetivo de un átomo de tarea programada. |
| R-TXT-CLAVE | esquema `comun` | Los textos se guardan como claves de traducción, nunca como texto incrustado. |
| R-TXT-DERIVADA | semántica | Las claves de texto se derivan del id: atomo.<id>.<campo>, atomo.<id>.riesgo, tema.<id>.<campo>, caracteristica.<id>.<campo> (RF-08). |
| R-TXT-ESTRUCTURA | esquema `atomo` | Claves de traducción del átomo. |
| R-VALOR-COHERENCIA | esquema `comun` | La forma JSON de 'valor' corresponde a 'tipo_dato': DWORD entero 0..4294967295, QWORD cadena decimal, BINARY/NONE hex minúscula, MULTI_SZ y lista_cadenas arreglo de cadenas. |
| R-VALOR-PAR | esquema `atomo` | valor y tipo_dato van juntos. |
| R-VALOR-PROHIBIDO | esquema `atomo` | La acción no lleva valor. |
| R-VALOR-REG | esquema `atomo` | Los átomos de registro usan tipos REG_*; los demás, tipos genéricos. |
| R-VALOR-REQUERIDO | esquema `atomo` | La acción exige valor y tipo_dato. |
| R-VALOR-TIPO-DATO | esquema `comun` | Tipos de registro REG_* y tipos genéricos para los demás átomos. |
