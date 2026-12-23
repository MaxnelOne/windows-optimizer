# T-027: contrato 1.5.0 (ajustes, ADR 0024)

Revisé la rama `claude/t-027-contrato-1-5-0` (`96048af` y `65a5432`, sobre `01bad03`). Probé en memoria con el motor de
la 0.4 (`b82e5dc`). [C] = comprobado ejecutando. [L] = deducido leyendo.

**Veredicto: apto, con un hallazgo medio (M-01) que conviene resolver antes de cargar datos en `catalogo/ajustes/`.**

## Lo comprobado
- `correr.py` sobre la punta de la rama da `RESULTADO: OK`: 447/447 vectores y 405/405 átomos con vector. [C]
- **Es MENOR para un motor de la 0.4** [C]:
  - abre un catálogo cuyo manifiesto dice 1.5.0 y trae un archivo de clase `ajustes`: lo ignora y usa los 405 átomos;
  - un átomo con un conflicto contra un id que no tiene, como los que viven en `ajustes/`, sigue visible y se detecta
    igual;
  - un `catalogo.json` con una clave `ajuste.*` se usa igual. El esquema de textos 1.4 la rechaza (R-I18N-ESTRUCTURA),
    pero el motor de la 0.4 no valida los textos contra el esquema y la clave sobra sin molestar. Que esto se cumpla
    depende de eso: un motor que sí validara los textos con el esquema 1.4 rechazaría el archivo. El C# todavía no existe;
    conviene que ADR 0008 diga que un texto de prefijo desconocido se ignora. [L]
  - El formato del respaldo no cambia: sin `establecer_bits` (P-58), la 0.5 escribe las mismas entradas que la 0.4.
- **`respaldo-anterior.json`**: 33 casos, 3 de la 0.1, 5 de la 0.2, 11 de la 0.3 y 14 de la 0.4. Cuadra con lo que
  comprobé en la parte 4 con los motores reales: la 0.4 revierte los respaldos de la 0.1, la 0.2 y la 0.3 hasta el estado
  inicial. [C] La enmienda del ADR 0008 (P-57) escribe esa garantía y dice que lo contrario no se promete. Está bien.
- **`estado_ajuste`** sigue la tabla de §3 en el mismo orden: no se pudo leer, actual, a medias (más aplicados y, si
  empatan, el primero), sin configurar u otro valor. Cuenta solo los visibles y, con menos de dos valores, da `sin_ajuste`.
  [L]
- **Reglas R-AJU-***: el código de `validar_ajustes` hace lo que dice REGLAS.md. Un detalle: en R-AJU-EXCLUYEN busca el
  conflicto solo desde un lado, pero R-REL ya exige que los conflictos se declaren de los dos lados. [L]

## M-01 (medio, A). Nada impide poner lo irreversible en un valor
§5 del ADR 0024 dice que no son ajustes las aplicaciones (96), lo irreversible (71) y la capacidad, y que siguen como
acción con su aviso (P-46). Ninguna regla lo exige: `validar_ajustes` no mira `reversion` ni el tipo. [L] Hoy, una opción
con un átomo irreversible o con `no_vuelve` puede tener un ajuste, y un valor del archivo de ajustes puede traer un
átomo irreversible. El contrato no dice si al elegirlo se pide la confirmación «SI» ni si se oculta con el interruptor de
lo irreversible. Propuesta: una regla R-AJU-REVERSIBLE con estas condiciones:
- todos los átomos de todos los valores tienen `reversion.estrategia` `restaurar_estado_previo`;
- ninguno tiene `no_vuelve`;
- ninguno es de tipo `appx` ni `capacidad`.
Con un caso inválido que la pruebe.

## Notas, no hallazgos
- `ausente`, en `estado_ajuste`, se define como «falta el valor de todos los objetivos del ajuste». Está claro para el
  registro. Para servicios, tareas y características, que no «faltan», conviene que el vector `ajuste.json` fije que
  `ausente` es falso, o decirlo en la docstring.
- Hoy no hay ningún archivo en `catalogo/ajustes/`: la clase existe, pero el catálogo publicado no la usa todavía.

## Agregado: `db1fa94` (simulador de aplicaciones como Windows)
- Con `db1fa94`, `correr.py` da `RESULTADO: OK`, con 449/449 vectores. [C]
- El cambio de la referencia: en el ámbito imagen, `instalado` ahora es lo que lista `-AllUsers`, que incluye otras
  cuentas y la app preparada sin ninguna cuenta, y `dejar` no lo escribe. Coincide con el motor de PowerShell, que para
  la imagen ya lista con `-AllUsers` (`Paquetes.cs`, sin SID). [L]
- No cambia ningún resultado: en el catálogo, la imagen solo tiene `desaprovisionar` (27 átomos), y los 69 `desinstalar`
  son de usuario. `desaprovisionar` tiene estrategia `ninguna` y se compara solo en `aprovisionado` (ADR 0022), así que
  que `instalado` quede listado en la imagen no afecta la detección ni la comparación entre fases. [L]
- No corrí los dos casos nuevos contra el motor de PowerShell: no hay un ejecutor de vectores de sesión sin Pester. [L]

Veredicto sin cambios: apto con M-01.

## M-01 cerrado (`6c91119`)
- R-AJU-REVERSIBLE está en REGLAS.md y en `validar_ajustes`: rechaza un átomo que no sea `reversible`, que tenga
  `no_vuelve` o que sea `appx` o `capacidad`. Se aplica a todos los átomos de los valores, también a los que vienen de las
  opciones. Tiene dos casos inválidos. [L] Con la punta de la rama, `correr.py` da `RESULTADO: OK`: 279/279 inválidos y
  193/193 reglas con caso. [C]
- Admitir el `comando` reversible (P-18) es coherente con el ADR 0006.
- La docstring de `estado_ajuste` fija que `ausente` es falso fuera del registro. El ADR 0008 ahora dice que se ignora un
  texto con un prefijo de clave desconocido. [L]
- El mismo commit trae los datos de la 0.5: 103 ajustes. Esos quedan para la revisión del catálogo entero. Para entonces,
  una nota: hay 549 átomos alcanzables, pero los vectores de átomos reales siguen cubriendo 405 (`[8b]`). Falta ver si los
  144 átomos nuevos de `ajustes/` necesitan vector. [C]

Veredicto: el contrato 1.5.0 está apto, sin hallazgos abiertos.
