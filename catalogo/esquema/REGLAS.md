# Reglas del contrato

Generado por `python -I pruebas/esquema/correr.py --escribir`. No editar a mano.

Cada regla tiene id estable. Las de esquema están en la anotación `x-regla` del subesquema;
las semánticas, en `herramientas/contrato/semantica.py`. Cada una tiene al menos un caso inválido
en `pruebas/esquema/invalidos/`.

Una regla **provisional** solo alcanza a tipos o acciones que todavía no se congelan (ADR 0008);
puede cambiar sin subir la versión MAYOR.

| Regla | Dónde | Estado | Qué exige |
|---|---|---|---|
| R-AGR-CARACTERISTICA | esquema `agrupacion` | congelado | Una característica agrupa átomos que el usuario aplica juntos. |
| R-AGR-ESTRUCTURA | esquema `agrupacion` | congelado | Documento de agrupación: temas y características. |
| R-AGR-ID-UNICO | semántica | congelado | Ids de temas y de características únicos. |
| R-AGR-REF-ATOMO | semántica | congelado | Los átomos de una característica existen en el catálogo. |
| R-AGR-REF-TEMA | semántica | congelado | El tema de una característica y el padre de un tema existen. |
| R-AGR-TEMA | esquema `agrupacion` | congelado | Un tema es una sección de la interfaz. |
| R-AJU-AJUSTE | esquema `ajustes` | congelado | Una opción con sus valores. |
| R-AJU-ATOMOS | semántica | congelado | Los átomos de un valor existen en el catálogo o en el archivo de ajustes, y cada átomo del archivo de ajustes está en un solo valor y en ninguna opción. |
| R-AJU-ESTADO | semántica | congelado | Un ajuste de dos valores es un interruptor: los dos llevan estado, uno activada y otro desactivada. Con tres o más, ninguno lleva estado. |
| R-AJU-ESTRUCTURA | esquema `ajustes` | congelado | Valores de cada opción para Activar, Desactivar y los desplegables (ADR 0024). |
| R-AJU-EXCLUYEN | semántica | congelado | Los valores de un ajuste se excluyen de a pares: algún átomo de uno está en conflicto con alguno del otro (ADR 0017, ADR 0024). |
| R-AJU-OPCION | semántica | congelado | Un ajuste es de una opción que existe, hay uno solo por opción, y los átomos de la opción son exactamente uno de sus valores (ADR 0024). |
| R-AJU-UNICO | semántica | congelado | Los ids de los valores de un ajuste no se repiten, y a lo sumo uno es como_viene_windows. |
| R-AJU-VALOR | esquema `ajustes` | congelado | Un valor del ajuste. |
| R-ALC-APPX | esquema `atomo` | congelado | Desinstalar para el usuario destino es alcance usuario; todo lo demás es sistema. |
| R-ALC-ARCHIVO | esquema `atomo` | provisional | Rutas bajo el perfil del usuario (USERPROFILE, LOCALAPPDATA, APPDATA, TEMP): alcance usuario; cualquier otra: sistema. |
| R-ALC-REG-HKCU | esquema `atomo` | congelado | Registro en HKCU: afecta al usuario destino, también bajo las ramas de directivas (H-02). |
| R-ALC-REG-MAQUINA | esquema `atomo` | congelado | Registro en HKLM o en una ruta explícita de HKU: afecta al sistema. |
| R-ALC-TIPO-SISTEMA | esquema `atomo` | congelado | Tipos que siempre tocan configuración de máquina. |
| R-ALC-VALOR | esquema `atomo` | congelado | Solo dos alcances. |
| R-APX-ACCION | esquema `atomo` | congelado | Acciones de appx. |
| R-APX-AMBITO | esquema `atomo` | congelado | desaprovisionar actúa sobre la imagen; desinstalar sobre usuario o todos_usuarios. |
| R-APX-OBJETIVO | esquema `atomo` | congelado | Objetivo de un átomo appx. |
| R-APX-REVERSION | esquema `atomo` | congelado | desaprovisionar no se revierte. desinstalar se revierte solo si el paquete viene en la imagen y sigue aprovisionado; si no, es irreversible (ADR 0021, P-18). |
| R-ATO-ESTRUCTURA | esquema `atomo` | congelado | Campos obligatorios del átomo y prohibición de campos desconocidos. |
| R-ATO-TIPO | esquema `comun` | congelado | Lista cerrada de tipos de átomo; agregar uno es un cambio MENOR del esquema (ADR 0004). |
| R-BCD-ACCION | esquema `atomo` | provisional | Acciones de BCD. |
| R-BCD-OBJETIVO | esquema `atomo` | provisional | Objetivo de BCD: entrada conocida y nombre de elemento de bcdedit en minúscula. |
| R-BCD-VALOR | esquema `atomo` | provisional | establecer lleva el valor textual; eliminar_valor no. |
| R-CAP-ACCION | esquema `atomo` | congelado | Acciones de capacidad. agregar no se ofrece (ADR 0021) y sigue provisional. |
| R-CAP-NOMBRE | esquema `atomo` | congelado | Nombre completo de capacidad: cinco partes separadas por ~ con versión al final. |
| R-CAP-REQUIERE | esquema `atomo` | congelado | Windows termina de quitar una capacidad al reiniciar (ADR 0021). |
| R-CAP-REVERSION | esquema `atomo` | congelado | Quitar una capacidad borra sus archivos: volver a agregarla pide Windows Update o un medio de instalación. Es irreversible (ADR 0021, P-18). |
| R-CMD-ACCION | esquema `atomo` | congelado | comando solo admite ejecutar. |
| R-CMD-CAPTURA | esquema `atomo` | congelado | Un comando que se revierte con código guarda antes el valor inicial: lleva consulta y captura (ADR 0021, P-18). |
| R-CMD-OBJETIVO | esquema `atomo` | congelado | Objetivo de comando: solo el intérprete. |
| R-CMD-VALOR | esquema `atomo` | congelado | El código a ejecutar va en valor como cadena no vacía. |
| R-COM-ARBOL-NIVELES | semántica | provisional | Un árbol de registro tiene como máximo 25 niveles de subclaves; más profundo no se captura y el átomo no se aplica (H-25). |
| R-COM-ARBOL-REGISTRO | esquema `comun` | provisional | Copia de un subárbol de registro, recursiva, con valores codificados igual que en los átomos y como máximo 25 niveles de subclaves (R-COM-ARBOL-NIVELES). Una clave que es un enlace lleva solo enlace. |
| R-COM-CODIGO | esquema `comun` | congelado | Bloque de código opaco: intérprete más texto no vacío. |
| R-COM-COMMIT | esquema `comun` | congelado | Commit de git completo: 40 dígitos hex en minúscula. |
| R-COM-GUID | esquema `comun` | provisional | GUID normalizado: minúsculas, sin llaves. |
| R-COM-ID-SIMBOLICO | esquema `comun` | congelado | Ids de temas, características y proyectos: minúsculas, dígitos, guiones y puntos. |
| R-COM-INTERPRETE | esquema `comun` | congelado | Intérpretes admitidos para código opaco. Los dos motores lo ejecutan en un proceso hijo (P-09). |
| R-COM-IP | esquema `atomo` | provisional | Dirección IPv4 en decimal con puntos o IPv6 en hex minúscula. |
| R-COM-MOMENTO | esquema `comun` | congelado | Fecha y hora ISO 8601 en UTC con sufijo Z, sin fracción o con milisegundos. |
| R-COM-SEMVER | esquema `comun` | congelado | Una versión de esquema es MAYOR.MENOR.PARCHE sin prefijos ni sufijos. |
| R-COM-SHA256 | esquema `comun` | congelado | SHA-256 en hex minúscula. |
| R-COM-SID | esquema `comun` | congelado | SID de Windows en forma textual S-1-... |
| R-DEF-ACCION | esquema `atomo` | provisional | Acciones de defender. |
| R-DEF-OBJETIVO | esquema `atomo` | provisional | establecer_preferencia apunta a una preferencia de Set-MpPreference y lleva valor; las exclusiones apuntan a clase+elemento y no llevan valor. |
| R-DET-COMANDO | esquema `atomo` | congelado | deteccion está si y solo si tipo es comando; los demás tipos se detectan según la tabla del ADR 0004. |
| R-DET-ESTRUCTURA | esquema `atomo` | congelado | consulta lleva código; no_detectable no. captura solo con consulta. |
| R-DNS-ACCION | esquema `atomo` | provisional | Acciones de dns. |
| R-DNS-OBJETIVO | esquema `atomo` | provisional | Objetivo de dns: qué adaptadores y qué familia IP. |
| R-DNS-VALOR | esquema `atomo` | provisional | establecer_servidores lleva una lista no vacía de IPs; restablecer_automatico no lleva valor. |
| R-ED-FAMILIA | esquema `comun` | congelado | Familias de edición; la tabla EditionID -> familia está en catalogo/datos/ediciones.json. |
| R-EDT-ESTRUCTURA | esquema `ediciones` | congelado | Tabla EditionID -> familia. |
| R-EDT-FILA | esquema `ediciones` | congelado | Una fila de la tabla. |
| R-EDT-UNICO | semántica | congelado | Cada EditionID aparece una sola vez (sin distinguir mayúsculas). |
| R-EFE-DIRECTIVA | esquema `atomo` | congelado | Una clave de directiva declara quién la puede pisar; una que no lo es no declara nada. |
| R-EFE-ESTRUCTURA | esquema `atomo` | congelado | Efectos de aplicar el átomo. |
| R-EFE-POLICIES | semántica | congelado | Un átomo de registro bajo SOFTWARE\Policies o SOFTWARE\Microsoft\Windows\CurrentVersion\Policies (sin distinguir mayúsculas) tiene es_directiva true. |
| R-EFE-REQUIERE | esquema `comun` | congelado | Lista cerrada de acciones posteriores. |
| R-EFE-RIESGO | esquema `atomo` | congelado | Lista cerrada de niveles de riesgo. |
| R-ERR-CODIGO | esquema `comun` | congelado | Lista cerrada de códigos de error comunes a los dos motores; cada uno tiene su texto error.<código en minúscula> (R-I18N-LISTAS). |
| R-EVI-CODIGO-INFERIDO | esquema `comun` | congelado | Que un proyecto de debloat lo haga no prueba compatibilidad: codigo_proyecto da como máximo nivel inferido. |
| R-EVI-DESCONOCIDO | esquema `comun` | congelado | nivel desconocido si y solo si fuente ninguna. |
| R-EVI-ESTRUCTURA | esquema `comun` | congelado | Toda afirmación sobre requisitos lleva fuente y nivel. |
| R-FIL-ACCION | esquema `atomo` | provisional | Acciones de archivo. |
| R-FIL-OBJETIVO | esquema `atomo` | provisional | Objetivo de un átomo de archivo: ruta absoluta con unidad o con variable de entorno en mayúsculas al principio; sin '..' ni barras normales. |
| R-FIL-PATRON | esquema `atomo` | provisional | patron y recursivo solo tienen sentido al vaciar una carpeta. |
| R-FIL-VALOR | esquema `atomo` | provisional | renombrar lleva el nombre nuevo (sin barras); las demás acciones no llevan valor. |
| R-FORMATO | semántica | congelado | Los archivos del catálogo están en forma canónica (canonico.archivo): mismo contenido, mismos bytes. |
| R-FWL-ACCION | esquema `atomo` | provisional | Acciones de firewall. |
| R-FWL-OBJETIVO | esquema `atomo` | provisional | Objetivo de firewall: nombre (Name, no DisplayName) de la regla. |
| R-FWL-REGLA | esquema `atomo` | provisional | Definición estructurada de una regla de firewall. |
| R-FWL-VALOR | esquema `atomo` | provisional | crear_regla lleva la definición de la regla; las demás acciones no llevan valor. |
| R-HST-ACCION | esquema `atomo` | provisional | Acciones de hosts. |
| R-HST-OBJETIVO | esquema `atomo` | provisional | Objetivo de hosts: un nombre de dominio en minúscula. |
| R-HST-VALOR | esquema `atomo` | provisional | agregar_entrada lleva la IP a la que se redirige; quitar_entrada no lleva valor. |
| R-I18N-ESPACIO | esquema `textos` | congelado | Las claves empiezan con el prefijo de su espacio. |
| R-I18N-ESTRUCTURA | esquema `textos` | congelado | Archivo de traducciones de un idioma. |
| R-I18N-FALTA | semántica | congelado | El idioma base (es) tiene todos los textos que se derivan de los ids: titulo y descripcion de cada átomo y característica, riesgo si el nivel es medio o alto, y titulo de cada tema. |
| R-I18N-HUERFANA | semántica | congelado | Toda clave del espacio catalogo del idioma base corresponde a un documento y a un campo conocido (0 claves huérfanas, RF-08). Opcionales: atomo.<id>.advertencia y tema.<id>.descripcion. |
| R-I18N-LISTAS | semántica | congelado | En es, el espacio error tiene exactamente un texto por código de comun#codigo_error, y el espacio ui, uno ui.filtro.<motivo> por motivo de comun#motivo_filtro. |
| R-I18N-MARCADOR | semántica | congelado | En un texto, toda llave es parte de un marcador {nombre} o está duplicada. |
| R-I18N-TEXTO | esquema `textos` | congelado | Texto: cadena no vacía, u objeto con la variable que decide el plural y sus formas CLDR (other obligatoria). |
| R-ID-DERIVADO | semántica | congelado | El id de cada átomo es el que da idatomo.derivar_id (ADR 0003). |
| R-ID-FORMATO | esquema `comun` | congelado | El id es '<prefijo de tipo>-' más 16 dígitos hexadecimales en minúscula (ADR 0003). |
| R-ID-UNICO | semántica | congelado | No hay dos átomos con el mismo id. |
| R-LOTE-ESTRUCTURA | esquema `lote` | congelado | Archivo del catálogo con átomos de un tipo. |
| R-LOTE-TIPO | semántica | congelado | Todos los átomos de un lote son del tipo del lote. |
| R-MAN-AL-DIA | semántica | congelado | El manifiesto lista exactamente los archivos del catálogo, con su hash y el hash total. |
| R-MAN-ARCHIVO | esquema `manifiesto` | congelado | Ruta relativa a catalogo/, con barras normales y sin segmentos que empiecen con punto. |
| R-MAN-ESTRUCTURA | esquema `manifiesto` | congelado | Índice del catálogo publicado. |
| R-MAN-PROVISIONAL | semántica | congelado | El manifiesto no publica lotes de un tipo provisional ni lotes con un átomo de una acción provisional (D-05, D-09). |
| R-NOMBRE-OBJETIVO | esquema `atomo` | congelado | Objetivo identificado solo por nombre. |
| R-OPT-ACCION | esquema `atomo` | congelado | Acciones de característica opcional. deshabilitar_quitando_carga no se ofrece (ADR 0021) y sigue provisional. |
| R-OPT-REQUIERE | esquema `atomo` | congelado | Windows termina de habilitar o deshabilitar una característica al reiniciar (ADR 0021). |
| R-OPT-REVERSION | esquema `atomo` | congelado | Habilitar o deshabilitar deja los archivos en el equipo: se revierte sin internet, con el estado previo (ADR 0021). |
| R-ORDEN | semántica | congelado | Los arreglos que son conjuntos están ordenados (relaciones, incluye, rangos y sus familias, pisable_por, procedencia, filas de tablas, átomos de un lote, características). |
| R-PROC-CLASE | esquema `atomo` | congelado | codigo_propio solo puede venir de este repo: de un proyecto o de Microsoft se toman únicamente hechos. |
| R-PROC-CODIGO-PROPIO | esquema `atomo` | congelado | Todo comando declara al menos una fuente codigo_propio: el código lo redactó el proyecto (RF-13). |
| R-PROC-FUENTE | esquema `atomo` | congelado | Cada clase de fuente lleva sus campos y ninguno de las otras; nada copiado. |
| R-PROC-LINEAS | semántica | congelado | En procedencia.linea, desde <= hasta. |
| R-PROC-LISTA | esquema `atomo` | congelado | Al menos una fuente. |
| R-PROC-MICROSOFT | esquema `atomo` | congelado | referencia es un archivo .admx si documento es admx; si no, una URL https de microsoft.com o github.com/MicrosoftDocs. |
| R-PROC-PROYECTO | semántica | congelado | procedencia.proyecto está en catalogo/datos/proyectos.json, que solo admite fuentes con estado solo_hechos (HoneCtrl está excluido, también como fuente secundaria). |
| R-PRY-ESTRUCTURA | esquema `proyectos` | congelado | Lista de proyectos fuente. |
| R-PRY-FILA | esquema `proyectos` | congelado | Un proyecto fuente. |
| R-PRY-LICENCIAS | semántica | congelado | Los ids de proyecto son exactamente los de docs/licencias/fuentes.json con permitido_tomar.estado solo_hechos; cualquier otro estado (dudoso, excluido...) es no permitido. |
| R-PRY-UNICO | semántica | congelado | Ids de proyecto únicos. |
| R-PWR-ACCION | esquema `atomo` | provisional | Acciones de energía. |
| R-PWR-OBJETIVO | esquema `atomo` | provisional | establecer_indice apunta a esquema+subgrupo+configuración+corriente y lleva un entero; activar_esquema apunta a un esquema y no lleva valor. |
| R-REG-ACCION | esquema `atomo` | congelado | Acciones de registro. |
| R-REG-BITS | semántica | congelado | establecer_bits: la máscara no es cero, bits no tiene nada fuera de la máscara y, en REG_BINARY, máscara y bits tienen el mismo largo (ADR 0024). |
| R-REG-BITS-FORMA | esquema `atomo` | congelado | establecer_bits: valor es {mascara, bits}; enteros para REG_DWORD y REG_SZ (número decimal en texto), hexadecimal byte a byte para REG_BINARY (ADR 0024). |
| R-REG-FORMA-UNICA | semántica | congelado | Un cambio de registro tiene una sola forma de escribirse (H-23): sin segmento Wow6432Node (se usa vista 32), sin ControlSet00N (se usa CurrentControlSet), y vista 32 solo en la lista cerrada de ramas que Windows redirige, con evidencia de Microsoft (D-12). Hoy la lista está vacía. |
| R-REG-HKU | semántica | congelado | Con colmena HKU, la ruta empieza con .DEFAULT, S-1-5-19 o S-1-5-20. S-1-5-18 se escribe .DEFAULT (es la misma clave) y el registro de una persona se escribe con HKCU. En un respaldo vale para los objetivos con destino maquina. |
| R-REG-NOMBRE | esquema `atomo` | congelado | Las acciones sobre valores llevan nombre; las acciones sobre claves no. |
| R-REG-OBJETIVO | esquema `atomo` | congelado | Objetivo de un átomo de registro. |
| R-REG-RUTA | esquema `atomo` | congelado | Ruta relativa a la colmena: segmentos no vacíos separados por una barra invertida, sin la colmena al principio. |
| R-REG-TIPO-ESPECIFICO | semántica | congelado | No se escribe como registro lo que tiene un tipo propio: inicio, creación o borrado de servicios, tareas programadas, reglas de firewall, esquemas de energía y BCD. |
| R-REL-CICLO | semántica | congelado | Las dependencias no forman ciclos. |
| R-REL-DEP-CONFLICTO | semántica | congelado | Un átomo no depende de un átomo con el que está en conflicto. |
| R-REL-ESTRUCTURA | esquema `atomo` | congelado | Listas de ids sin repetir. |
| R-REL-EXISTE | semántica | congelado | Todo id de depende_de y conflictos existe en el catálogo. |
| R-REL-MISMO-OBJETIVO | semántica | congelado | Se declaran en conflicto dos átomos que tocan la misma propiedad del mismo objetivo con otro efecto, y el que elimina una clave con todo el que escribe en ella o debajo. Dos establecer_bits del mismo valor chocan solo si sus máscaras se tocan y escriben distinto ahí (ADR 0024). No alcanza a comando. |
| R-REL-PROPIO | semántica | congelado | Un átomo no se referencia a sí mismo en relaciones. |
| R-REL-SIMETRIA | semántica | congelado | Si A está en conflicto con B, B está en conflicto con A. |
| R-REQ-ARQ | esquema `atomo` | congelado | Lista de arquitecturas, o ['*'] para todas. |
| R-REQ-ARQ-VALOR | esquema `comun` | congelado | Arquitectura del sistema operativo (no del proceso). |
| R-REQ-BUILD | esquema `atomo` | congelado | Lista no vacía de rangos de build unidos por o; ausente si vale cualquier build. |
| R-REQ-BUILD-RANGO | semántica | congelado | En cada rango de requisitos.build, minimo <= maximo cuando hay maximo. |
| R-REQ-EDICIONES | esquema `atomo` | congelado | Lista de familias, o ['*'] para todas; '*' no se mezcla con familias. |
| R-REQ-ESTRUCTURA | esquema `atomo` | congelado | Ediciones, build y arquitecturas, cada uno con evidencia. |
| R-REV-COMANDO | esquema `atomo` | congelado | Un comando se revierte con código o no se revierte. Con código, guarda antes el valor inicial (R-CMD-CAPTURA, ADR 0021). |
| R-REV-ESTRATEGIA | esquema `atomo` | congelado | El motivo coincide con la estrategia, y codigo está si y solo si la estrategia es codigo. |
| R-REV-ESTRUCTURA | esquema `atomo` | congelado | Estructura de la reversión. |
| R-REV-MOTIVO | esquema `atomo` | congelado | Cada reversibilidad tiene su conjunto de motivos y de estrategias. |
| R-REV-NO-VUELVE | esquema `atomo` | congelado | no_vuelve solo tiene sentido si el cambio se revierte. |
| R-REV-NO-VUELVE-RIESGO | semántica | congelado | Un átomo con reversion.no_vuelve tiene riesgo medio o alto, así lleva el texto atomo.<id>.riesgo que dice qué se pierde (ADR 0022). |
| R-REV-TIPO | esquema `atomo` | congelado | Los tipos que no son comando no llevan código de reversión. |
| R-RSP-ANCESTRO | semántica | congelado | ancestro_existente es una parte inicial de objetivo_resuelto.ruta, por segmentos enteros, más corta que ella. Cada una de claves_restantes es la ruta o una parte inicial suya, más larga que ancestro_existente; si la clave existía, no hay claves_restantes. |
| R-RSP-CAPTURA | esquema `respaldo` | congelado | Si no se pudo capturar, no se aplica: omitido nunca lleva estado_previo; todo otro resultado lo lleva, junto con objetivo_resuelto. |
| R-RSP-COMPLETO | semántica | congelado | Un respaldo completo no tiene entradas pendientes. |
| R-RSP-CRUDO | semántica | congelado | En estado_previo, tipo_dato y valor son la forma legible exacta de crudo: están si y solo si codificarlos (ADR 0004) da los mismos tipo y bytes. |
| R-RSP-ENTRADA | esquema `respaldo` | congelado | Una entrada del respaldo. |
| R-RSP-ERROR | esquema `respaldo` | congelado | error si y solo si resultado es fallido u omitido. |
| R-RSP-ESTRATEGIA | esquema `respaldo` | congelado | codigo_reversion y deteccion si y solo si la estrategia es codigo. |
| R-RSP-ESTRUCTURA | esquema `respaldo` | congelado | Documento respaldo.json de una sesión de aplicación. |
| R-RSP-HKU-SID | semántica | congelado | Un objetivo_resuelto de registro con destino usuario lleva el sid de usuario_destino; sin usuario_destino no hay entradas con ese destino. |
| R-RSP-ID | esquema `respaldo` | congelado | UUID en minúscula. |
| R-RSP-OBJ-ARCHIVO | esquema `respaldo` | provisional | Archivo resuelto: ruta absoluta sin variables ni segmentos '..'. |
| R-RSP-OBJ-DESTINO | esquema `respaldo` | congelado | maquina: colmena y sin sid; usuario: HKU y sid; perfil_default: ni colmena ni sid. |
| R-RSP-OBJ-REGISTRO | esquema `respaldo` | congelado | Registro resuelto: HKCU nunca aparece. |
| R-RSP-PREVIO-APPX | esquema `respaldo` | congelado | Instalación y aprovisionamiento previos. |
| R-RSP-PREVIO-ARCHIVO | esquema `respaldo` | provisional | Existencia y copia opcional, siempre dentro de archivos/ (sin segmentos '.' ni '..'). |
| R-RSP-PREVIO-BCD | esquema `respaldo` | provisional | Valor previo del elemento BCD. |
| R-RSP-PREVIO-CAP | esquema `respaldo` | congelado | Estado previo de la capacidad. |
| R-RSP-PREVIO-COMANDO | esquema `respaldo` | congelado | Lo que escribió la captura antes de cambiar; sin captura, vacío. |
| R-RSP-PREVIO-DEFENDER | esquema `respaldo` | provisional | Valor previo de la preferencia o existencia de la exclusión. |
| R-RSP-PREVIO-DNS | esquema `respaldo` | provisional | Servidores previos por adaptador. |
| R-RSP-PREVIO-ENERGIA | esquema `respaldo` | provisional | Índice previo o esquema activo previo. |
| R-RSP-PREVIO-EXISTIA | esquema `respaldo` | congelado | ancestro_existente si y solo si la clave no existía; crudo si y solo si el valor existía; tipo_dato y valor, juntos y solo con crudo; un valor no existe sin su clave. |
| R-RSP-PREVIO-FIREWALL | esquema `respaldo` | provisional | Existencia, habilitación y definición previa. |
| R-RSP-PREVIO-HOSTS | esquema `respaldo` | provisional | Líneas previas del dominio. |
| R-RSP-PREVIO-OPT | esquema `respaldo` | congelado | Estado DISM previo. |
| R-RSP-PREVIO-REGISTRO | esquema `respaldo` | congelado | Estado previo de un valor o una clave de registro. |
| R-RSP-PREVIO-SERVICIO | esquema `respaldo` | congelado | Inicio y ejecución previos. establecer_inicio lleva existia (siempre true), inicio y en_ejecucion; retrasado, solo si queda una marca de inicio diferido sin efecto. |
| R-RSP-PREVIO-TAREA | esquema `respaldo` | congelado | deshabilitar y habilitar llevan existia (siempre true) y habilitada. |
| R-RSP-REG-ACCION | esquema `respaldo` | congelado | Registro: acciones conocidas y estrategia que no es codigo. |
| R-RSP-REG-NOMBRE | esquema `respaldo` | congelado | El objetivo resuelto lleva nombre en las acciones sobre valores y no lo lleva en las acciones sobre claves. |
| R-RSP-REG-PREVIO | esquema `respaldo` | congelado | Cada acción captura lo suyo: las de valor, valor_existia; las de clave, no. arbol no va en las de valor ni en crear_clave. |
| R-RSP-REG-PREVIO-CLAVE | esquema `respaldo` | provisional | eliminar_clave captura arbol si y solo si la clave existía. |
| R-RSP-REG-VALOR | esquema `respaldo` | congelado | valor y tipo_dato del átomo se copian si y solo si es registro / establecer_valor (tipo_dato nunca aparece en otros tipos). |
| R-RSP-REVERSION | esquema `respaldo` | congelado | Un intento de reversión; error si y solo si fallido u omitido. |
| R-RSP-REVERSIONES | semántica | congelado | Solo tienen reversiones las entradas aplicado, fallido o pendiente con estrategia distinta de ninguna, y después de un intento revertido no hay otro. |
| R-RSP-SECUENCIA | semántica | congelado | Las entradas de un respaldo tienen secuencia 1, 2, 3... sin huecos. |
| R-RSP-VALOR-CRUDO | esquema `respaldo` | congelado | Número de tipo de Windows y bytes en hexadecimal en minúscula. |
| R-RSP-YA-ESTABA | semántica | congelado | En una entrada ya_estaba_aplicado, estado_previo es el estado que deja la acción. |
| R-SVC-ACCION | esquema `atomo` | congelado | Acciones de servicio. detener, iniciar y eliminar no se ofrecen (ADR 0019) y siguen provisionales. |
| R-SVC-OBJETIVO | esquema `atomo` | congelado | Objetivo de un átomo de servicio. |
| R-SVC-REQUIERE | semántica | congelado | establecer_inicio no detiene ni arranca nada: efectos.requiere es reiniciar o, en una plantilla por usuario, cerrar_sesion (ADR 0019). |
| R-SVC-VALOR | esquema `atomo` | congelado | establecer_inicio lleva un tipo de inicio; las demás acciones no llevan valor. Los inicios de los controladores (arranque y sistema) no se ofrecen. |
| R-TSK-ACCION | esquema `atomo` | congelado | Acciones de tarea programada. eliminar no se ofrece (ADR 0019) y sigue provisional. |
| R-TSK-OBJETIVO | esquema `atomo` | congelado | Objetivo de un átomo de tarea programada. |
| R-TXT-CLAVE | esquema `comun` | congelado | Los textos se guardan como claves de traducción, nunca como texto incrustado. |
| R-VALOR-COHERENCIA | esquema `comun` | congelado | La forma JSON de 'valor' corresponde a 'tipo_dato': DWORD entero 0..4294967295, QWORD cadena decimal 0..18446744073709551615, BINARY/NONE hex minúscula, MULTI_SZ arreglo de cadenas no vacías; ninguna cadena lleva U+0000. Así cada valor tiene una sola codificación en bytes (ADR 0004). |
| R-VALOR-PROHIBIDO | esquema `atomo` | congelado | La acción no lleva valor. |
| R-VALOR-REG | esquema `atomo` | congelado | tipo_dato aparece solo en registro / establecer_valor y establecer_bits; en los demás casos la forma la fijan el tipo y la acción (D-06, ADR 0024). |
| R-VALOR-REQUERIDO | esquema `atomo` | congelado | establecer_valor de registro exige valor y tipo_dato. |
| R-VALOR-TIPO-DATO | esquema `comun` | congelado | Solo tipos de registro REG_*: en los demás tipos de átomo la forma de valor la fijan el tipo y la acción (D-06). |
