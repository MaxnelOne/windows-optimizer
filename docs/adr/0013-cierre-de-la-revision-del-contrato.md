# 0013. Cierre de la revisión del contrato v1

Estado: aceptado (T-004). El contrato 1.0.0 quedó **congelado** el 2026-12-15: R lo aprobó en la
comprobación final (`docs/revisiones/T-004.md`) y el usuario dio su OK.

## Contexto
R revisó el contrato como consumidor (`docs/revisiones/T-003.md`): 28 hallazgos, 9 bloqueantes, y 7
simplificaciones. Después se decidió pedir siempre administrador (P-13), que cambia varias propuestas.
Este documento dice dónde terminó cada una.

En la segunda revisión (`docs/revisiones/T-004.md`) R confirmó los 9 bloqueantes y pidió 6 correcciones más,
con 6 hallazgos nuevos. Su destino está en "Segunda revisión".

## Decisión

### Bloqueantes
Los casos de prueba de cada uno están en `pruebas/esquema/bloqueantes.json`, y
`python -I pruebas/esquema/comparar_con_anterior.py` comprueba que fallan con el contrato anterior
(`ffe5fbc`; para la segunda revisión, `3faf4f5`) y pasan con este.

| Hallazgo | Estado | Cómo | Dónde |
|---|---|---|---|
| H-01 revertir dejaba claves | resuelto | `clave_existia` + `ancestro_existente`; al revertir se borran las claves creadas que estén vacías, y las que no se reintentan (`claves_restantes`) | ADR 0007, `previo_registro`, R-RSP-PREVIO-EXISTIA, R-RSP-ANCESTRO |
| H-02 HKCU y permisos | resuelto, distinto de R | `alcance` = a quién afecta; `colmena` y `destino` = dónde se escribe. HKCU es siempre usuario y va a `HKU\<SID>` | ADR 0005, R-ALC-REG-HKCU, R-RSP-OBJ-DESTINO |
| H-03 el respaldo no contaba los fallos | resuelto, distinto de R | sin captura no se aplica; `omitido` = no se intentó escribir, `fallido` = se intentó y se puede revertir; `reversiones[]` con error y cuenta. No hacen falta `captura` ni `se_intento_escribir`: se deducen | ADR 0007, R-RSP-CAPTURA, R-RSP-ERROR, R-RSP-REVERSION |
| H-04 respaldo no autocontenido | resuelto para `registro` | la entrada copia `estrategia`, `requiere`, `valor` y `tipo_dato`; campos exigidos por acción | ADR 0007, R-RSP-REG-*, R-RSP-ENTRADA. Los demás tipos, en su rebanada |
| H-05 "ausente" era ambiguo | resuelto | al eliminar, ausente = `aplicado`; columna "no aplicable si" por fila | ADR 0004 |
| H-06 EXPAND_SZ y DWORD | resuelto | se lee en crudo: sin expandir y sin signo (P-15) | ADR 0004, R-VALOR-COHERENCIA |
| H-07 Microsoft como fuente | resuelto | `clase_fuente: microsoft` con `respalda: cambio / relacionado` | ADR 0010, R-PROC-FUENTE, R-PROC-MICROSOFT |
| H-08 motor viejo, catálogo nuevo | resuelto | campos críticos: lo desconocido oculta ese átomo, el resto sigue. Se agregan a la lista de R `tipo_dato`, `deteccion` y `relaciones` | ADR 0008 |
| H-09 filtro | resuelto | motivos `IRREVERSIBLE`, `USUARIO_DESTINO` y `DEPENDENCIA`; sin `ALCANCE`; los opacos corren en los dos motores | ADR 0006 |

### Importantes y menores

| Hallazgo | Estado | Cómo | Dónde |
|---|---|---|---|
| H-10 conflictos falsos | resuelto | se compara la propiedad que se toca; `comando` queda fuera | ADR 0003, R-REL-MISMO-OBJETIVO |
| H-11 plan | resuelto | ADR propio | ADR 0011, `plan.json` |
| H-12 revertido por fuera | resuelto en parte, resto descartado | se excluye lo que no se detecta. Dar lectura al usuario destino no hace falta: el programa siempre es administrador | ADR 0011, ADR 0007 |
| H-13 respaldo editable | resuelto, distinto de R | una sola raíz en la que solo escriben administradores, comprobada antes de usarla; sin `..` ni enlaces | ADR 0007, R-RSP-PREVIO-ARCHIVO, `raiz-respaldos.json` |
| H-14 rangos de build | resuelto | `build.rangos` con `ubr_minimo` y `familias` | ADR 0006, R-REQ-BUILD |
| H-15 perfil Default | resuelto (reservado) | `destino: perfil_default`; nadie lo escribe todavía (P-11) | ADR 0005, R-RSP-OBJ-DESTINO |
| H-16 appx | resuelto en T-017 (ADR 0021), sin `paquetes[]` ni `patron` | propuesta de R: `aprovisionado` solo para imagen y todos los usuarios, `paquetes[]`, `patron` como alternativa a `nombre`, reinstalar solo desde la cuenta del usuario | tipo provisional |
| H-17 servicios | resuelto en T-016 (ADR 0019), sin el paso al registro | propuesta de R: API primero y registro si está protegido; `establecer_inicio` no detiene; instancias que ya no existen se ignoran. La columna "aplicar" ya está para `registro` | ADR 0019, tipo cerrado en 1.2.0 |
| H-18 comandos | resuelto en T-017 (ADR 0021), con captura del valor inicial | propuesta de R: proceso hijo 5.1 de 64 bits, `-NoProfile -NonInteractive`, código de salida 0/1/otro, tiempo límite escrito | tipo provisional |
| H-19 otros tipos | características y capacidades resueltas en T-017 (ADR 0021); el resto, diferido | características y capacidades: los estados pendientes cuentan como aplicados; firewall: crear y eliminar solo `OptimizerRebuild-*`; hosts: copia y hash del archivo; archivo: formato de la copia de carpetas | tipos provisionales |
| H-20 dominio, MDM, Server Core | resuelto | `administracion {dominio, mdm}` e `instalacion`, con su API | ADR 0006, `respaldo.entorno` |
| H-21 manifiesto | resuelto | ADR propio | ADR 0012, R-MAN-* |
| H-22 RF-13 sin regla | resuelto | sin clases `*_copiado` ni `pendiente_licencia`; todo `comando` lleva `codigo_propio`; las fuentes salen de los estados de E | ADR 0010, R-PROC-CLASE, R-PROC-CODIGO-PROPIO, R-PROC-PROYECTO |
| H-23 dos ids para un cambio | resuelto para `registro` | una sola forma de escribirlo. `hosts` como `archivo` se ve en su rebanada | ADR 0003, R-REG-FORMA-UNICA, R-REG-HKU, R-REG-TIPO-ESPECIFICO |
| H-24 borrar `C:` | diferido: rebanada de archivos (etapa 3) | propuesta de R: lista cerrada de variables, al menos un segmento después de la raíz, sin `X:\Users\…` | tipo provisional |
| H-25 límites de JSON | resuelto | 25 niveles, sin nulos, releer el respaldo; tabla de trampas para los motores | ADR 0001, ADR 0007, ARQUITECTURA, R-COM-ARBOL-NIVELES |
| H-26 vectores de id | resuelto | 5 casos difíciles; los motores no recalculan ids | ADR 0003, `nucleos_dificiles.json` |
| H-27 huecos de validación | resuelto, salvo un punto | máximo de QWORD, `completo` sin pendientes, tipos REG raros (ahora se respaldan en crudo, P-15), ejemplo de comando cambiado. `puertos_remotos` sin protocolo: rebanada de firewall | R-VALOR-COHERENCIA, R-RSP-COMPLETO, ADR 0007 |
| H-28 mutex, plurales, llaves | resuelto | acceso denegado = ocupado; regla de plural de `es`; llaves dobles | ADR 0007, ADR 0009, R-I18N-MARCADOR |

Los diferidos son seguros: el manifiesto no publica tipos provisionales (R-MAN-PROVISIONAL).

### Segunda revisión: los 6 puntos obligatorios

| Punto | Estado | Cómo | Dónde |
|---|---|---|---|
| 1 · N-01, D-12 `vista: 32` | resuelto | rechazada, salvo en una lista cerrada que hoy está vacía | ADR 0003, R-REG-FORMA-UNICA |
| 2 · P-15 `previo_registro` | resuelto | `crudo {tipo, datos}` obligatorio si el valor existía, y lo único que se usa para revertir; `tipo_dato` y `valor`, ayuda exacta | ADR 0007, R-RSP-VALOR-CRUDO, R-RSP-PREVIO-EXISTIA, R-RSP-CRUDO |
| 3 · P-15 codificación | resuelto | bytes de cada uno de los 7 tipos, uno a uno; se compara por tipo y bytes | ADR 0004, R-VALOR-COHERENCIA, `codificacion.json` |
| 4 · D-09 `eliminar_clave` | resuelto | acción provisional; manifiesto, filtro y reversión miran tipo y acción; ejemplos y vectores en archivos `provisional-*` | ADR 0008, ADR 0006, R-MAN-PROVISIONAL, R-RSP-REG-PREVIO-CLAVE |
| 5 · P-17 primero se respalda todo | resuelto (precisado por el usuario) | dos fases; espacio calculado y reservado; releer y comparar antes de escribir (`MODIFICADO_ANTES`); qué queda y qué se ve después de un corte | ADR 0007, ADR 0011, `sesion.json`, `espacio.json` |
| 5 · D-10 revertir, con la misma regla | resuelto (precisado por el usuario) | sin leer el respaldo entero o sin espacio, no empieza | ADR 0007, ADR 0011, `reversion-varias.json` |
| P-16 enlaces | previsto, provisional | se guardan como enlace y se recrean, sin seguirlos; `estrategia: ninguna` sigue siendo posible si el ensayo falla | ADR 0007, R-COM-ARBOL-REGISTRO |
| 6 · P-18, D-11 marcas de los comandos | resuelto | sin marca propia; `recomendacion` queda en recomendada y opcional, y una desconocida se trata como opcional; la parte de `comando` de R-REV-TIPO pasó a R-REV-COMANDO, provisional | ADR 0006, ADR 0007, ADR 0008 |

### Segunda revisión: hallazgos

| Hallazgo | Estado | Cómo | Dónde |
|---|---|---|---|
| N-01 dos ids con `vista: 32` | resuelto | punto 1 | ADR 0003 |
| N-02 regla de RF-10 | resuelto | se mira la última entrada que tocó el mismo objetivo, de cualquier átomo | ADR 0011, `deshecho-por-fuera.json` |
| N-03 vectores que no alcanzan | resuelto | vectores para los 16 motores equivocados, y para juntar `requiere`, abrir un respaldo más nuevo y rechazar un hash. `python -I pruebas/esquema/motores_equivocados.py` lo comprueba | `pruebas/vectores/contrato/` |
| N-04 entradas que ningún motor produce | resuelto | `claves_restantes` dentro de lo que creó la entrada, HKU sin SID de personas, `ya_estaba_aplicado` con su estado | R-RSP-ANCESTRO, R-REG-HKU, R-RSP-YA-ESTABA |
| N-05 falla la relectura | resuelto | `fallido` con `ACCESO_DENEGADO` | ADR 0004 |
| N-06 colmena sin cargar | resuelto | siempre falla con `COLMENA_NO_CARGADA` | ADR 0005 |

### Pendiente de comprobar escribiendo (T-009a, en la máquina virtual)
En la PC del usuario solo se lee (P-14). **Ya se probó, salvo el corte de luz real, PS 7 y C#: resultados en el ADR
0015.** La lista queda como se escribió:
- `RegSetValueExW` deja exactamente el tipo y los bytes pedidos, con los 7 tipos, un tipo desconocido y los
  valores mal formados de `codificacion.json`.
- El respaldo en crudo que guarda un motor lo repone el otro: PS 5.1, PS 7 y C#.
- Qué error da Windows en cada causa de P-17 (disco lleno, sin permiso) y que el reemplazo del archivo no
  pierde el respaldo anterior.
- Claves enteras, para cerrar `eliminar_clave`: copia con permisos propios y heredados, clave abierta por
  otro programa, subclaves volátiles, más de 25 niveles; y un enlace: borrar, restaurar, y que
  el enlace quede idéntico y el destino no cambie (P-16).
- Que con el disco casi lleno no se aplica ni se revierte nada; que la reserva alcanza para la última
  actualización; y que un corte de luz en cualquier momento deja un respaldo entero con todos los estados
  previos (P-17, D-10).

### Simplificaciones

| Id | Resultado |
|---|---|
| S-01 congelar solo núcleo y `registro` | aplicada (ADR 0008) |
| S-02 quitar lo que se deduce | aplicada: fuera `textos`, `riesgo.motivo`, `alcance_regla` y `portabilidad`; `deteccion` solo en `comando` |
| S-03 `predeterminado` opcional | aplicada, quitándolo del todo: ningún requisito lo pide y agregarlo es MENOR |
| S-04 quitar `atomo_inverso` | aplicada (ADR 0007) |
| S-05 `tipo_dato` solo en `registro` | aplicada; cambiaron los ids de 11 ejemplos, ninguno de `registro` |
| S-06 quitar las clases copiadas | aplicada (ADR 0010) |
| S-07 quitar `x86` | aplicada |
| Opcional: procedencia en un archivo aparte | descartada por ahora: complica las herramientas y todavía no hay catálogo que medir. Los motores no la usan, así que volverla opcional y publicarla aparte es un cambio MENOR |

### Hallazgos nuevos de T-004
- **Permisos de las claves.** El árbol de un `eliminar_clave` no guarda permisos, así que recrearlo podría
  cambiar quién puede escribir. Por eso la acción quedó provisional (D-09, ADR 0007).
- **`%ProgramData%` deja crear carpetas a cualquier usuario**: alguien podría crear antes la raíz de
  respaldos. Por eso se comprueba en lugar de suponer que es nuestra (ADR 0007).

## Alternativas
- Responder cada hallazgo en el documento que cambia, sin una tabla: no permite ver qué falta. Descartado.

## Consecuencias
- Quien abra la rebanada de un tipo empieza por las filas diferidas de esta tabla.
- Desde el congelado, todo cambio sigue el ADR 0008: MAYOR, MENOR o PARCHE.
