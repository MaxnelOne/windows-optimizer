# T-017, parte 1: revisión temprana de la 0.3 (solo lo de A)

Versión: `claude/t-017-apps-y-caracteristicas` @ `68554a2`: contrato 1.3.0, ADR 0021, 64 opciones y 107 cambios nuevos. No
hay motor: miré el contrato, los vectores y el catálogo. [C] = comprobado ejecutando. [L] = deducido leyendo.

**Veredicto: el contrato está bien encaminado y ningún vector contradice el ADR. Hay dos cosas para que A corrija ya
(M-01 y M-02) y una para medir antes de que B implemente (M-03).**

## Hallazgos

### M-01 (medio, A). «Desactivar Copilot» promete más de lo que hace la directiva y no avisa lo que no vuelve
- La descripción de la opción dice que la directiva «los quita en todas las cuentas». `RemoveMicrosoftCopilotApp` quita solo la
  aplicación Copilot, no Microsoft 365 Copilot, y solo donde están instaladas las dos, no la instaló la persona y no se abrió en
  28 días. Eso dice la página de Microsoft, y también la descripción del propio átomo: la opción contradice a su átomo. [L]
- «Al revertir vuelve sin internet» vale para la cuenta de la persona. En las otras cuentas, lo que Windows desinstaló por la
  directiva no vuelve al borrar el valor: Microsoft dice que se puede volver a instalar, y eso es desde la Tienda. Sobre lo que
  Windows desinstala por su cuenta, la opción es irreversible y no lo dice (P-18). [L]
- Microsoft da la directiva desde Windows 11 24H2 (26100), y el átomo pide build ≥ 22000. [L]
- Pro: la contradicción es real en learn (la tabla no marca Pro y el texto dice «Professional»). Pero la ADMX de esta PC (26300)
  da `SUPPORTED_Windows_11_0_NOSERVER_ENTERPRISE_EDUCATION_PRO_SANDBOX`: incluye Pro explícitamente. [C] Esa es evidencia
  verificada para `ediciones`, que hoy dice «ninguna». La advertencia que le cuenta la duda a la persona («Microsoft se
  contradice…») sobra si se cita la ADMX; V-11 sigue siendo la prueba de que hace efecto.
- Arreglo (A): que la descripción diga qué quita la directiva y con qué condiciones; que diga que en las otras cuentas no vuelve
  al revertir (o sacar la directiva de la opción y dejar solo lo de la cuenta); build ≥ 26100; ediciones desde la ADMX.

### M-02 (medio, A). La hibernación dice «vuelve como estaba», y se guarda solo `HibernateEnabled`
- La captura guarda solo `HibernateEnabled`. `powercfg /hibernate off` borra `hiberfil.sys`; al volver con `on`, el tipo de
  archivo (`/type reduced|full`) y su tamaño no se guardaron ni se reponen. Que vuelva igual no está medido (V-10 mide solo
  `HibernateEnabled`). [L]
- El código de reversión corre `on` si el valor inicial «no es 0». El ADR dice «solo si era 1». Con una captura vacía o
  rara enciende la hibernación. [L]
- La consulta y la captura usan `-ErrorAction Stop`. Si falta el valor, la consulta termina con código 1 (`no_aplicado`, no
  desconocido) y la captura no escribe nada. El ADR no dice qué pasa con una captura fallida: tendría que ser
  `CAPTURA_IMPOSIBLE`, no un `valor_inicial` vacío. [L]
- Arreglo (A): capturar también el tipo de archivo (o decir en el texto que vuelve con el tamaño por omisión), poner `-eq '1'`
  en la reversión y escribir en el ADR que una captura sin línea, o con código distinto de 0, es `CAPTURA_IMPOSIBLE`.

### M-03 (medio, A con D). Apagar una característica madre apaga a sus hijas, y revertir no las enciende
DISM deshabilita las hijas al deshabilitar la madre, y `Enable-WindowsOptionalFeature` sin `-All` no las vuelve a habilitar.
[L: no pude medirlo. La Sandbox no tiene ninguna de las 8 características, ni aplicaciones aprovisionadas aparte de Edge, ni
`Get-WindowsCapability` sin red: 0x80072ee6. C]
- «Desactivar PowerShell 2» tiene `...V2Root` y después `...V2`. Al aplicar, la madre apaga a la hija; la entrada de la hija queda
  `ya_estaba_aplicado` y no se revierte. Revertir enciende solo la madre: la hija queda apagada y el estado previo se pierde.
  Con el orden inverso (hija primero) volvería bien. En 26100 o más nuevo PowerShell 2 ya no está, así que hoy se oculta.
- «Desactivar los componentes heredados» apaga `LegacyComponents`, madre de `DirectPlay`. DirectPlay no está en el respaldo: si
  estaba encendido para un juego viejo, no vuelve.
- Arreglo (A): en el ADR, o guardar y reponer las hijas, o prohibir átomos sobre una madre con hijas; en el catálogo, hija antes que
  madre. Agregar el caso a V-8 y un vector madre-hija.

### B-01 (bajo, A). La simulación de comandos tiene un solo valor por intérprete
`referencia.py` y los vectores simulan `comandos: {interprete: {actual, deja}}`, y el objetivo de un comando es solo su
intérprete. Con dos comandos de `powershell` en un mismo plan, la simulación los mezcla. Además, la consulta de los átomos de
los vectores es `exit 1` literal, y aun así `comando-aplicado` espera `aplicado`: un motor que ejecute la consulta da otra cosa.
Hoy hay un solo comando. [L] Arreglo (A): identificar el comando por el id del átomo en la simulación y avisarlo en el README
de los vectores.

## Lo comprobado
- **Vectores, a mano contra el ADR: 34 de 34** (16 de detección, 14 de ida y vuelta, 4 de filtro), no 10. Coinciden todos:
  aprovisionado o no, `FUENTE_NO_DISPONIBLE` cuando falta el paquete o la carga, pendientes que cuentan como el estado al que
  van, `desaprovisionar` y `capacidad` sin reversión, el comando que guarda y repone el valor, `MODIFICADO_DESPUES` y su
  confirmación, irreversibles ocultos salvo el interruptor, y `USUARIO_DESTINO` cuando otra cuenta elevó el programa. [L]
- P-18: los 69 átomos de aplicaciones de la Tienda y de «cuentas nuevas» (desaprovisionar) y la capacidad están `irreversible`; los 27 de aplicaciones de la imagen, las 8 características y el comando, `reversible`. Cada aplicación avisa
  que se borran sus datos y que vuelve «como recién instalada», y las que guardan cosas (Notas rápidas, Outlook, juegos)
  dicen qué se pierde. [C]
- P-32: 106 de 106 átomos nuevos de los tipos nuevos lo cumplen; las citas ADMX coinciden 134 de 134; las citas learn nombran
  lo citado. P-36: ningún título de opción repetido y ningún átomo en dos opciones. P-38: ningún título negativo. La validación del contrato da `RESULTADO: OK`. [C]
- Tienda, Calculadora, impresión y búsqueda: ningún átomo nuevo toca la Tienda, la Calculadora, los paquetes de los que
  dependen (VCLibs, UI.Xaml, DesktopAppInstaller), la cola de impresión ni la búsqueda. Las dos características de impresión
  dejan andar las impresoras USB, de red y PDF, y lo dicen. [C]
- P-31: no encontré una opción nueva que debilite la seguridad. Apagar PowerShell 2 la mejora. «Quitar Asistencia rápida» y
  «Cámara» avisan lo que se pierde. [L]

## Lo que no miré
Nada en un Windows completo (V-6 a V-11): si una aplicación vuelve sin red, si la Tienda la ofrece, las características con el
reinicio en el medio, la hibernación y la directiva de Copilot en Pro. Tampoco miré el pipeline (`aplicaciones.py`), la cobertura
de `INVENTARIO-APLICACIONES.md`, las 64 opciones una por una contra cada fuente, ni el motor (no existe todavía).
