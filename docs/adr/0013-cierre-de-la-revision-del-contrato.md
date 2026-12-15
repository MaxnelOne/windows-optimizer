# 0013. Cierre de la revisión del contrato v1

Estado: aceptado (T-004). El contrato 1.0.0 queda **candidato a congelar**: lo confirma la orquestadora
después de que R revise.

## Contexto
R revisó el contrato como consumidor (`docs/revisiones/T-003.md`): 28 hallazgos, 9 bloqueantes, y 7
simplificaciones. Después se decidió pedir siempre administrador (P-13), que cambia varias propuestas.
Este documento dice dónde terminó cada una.

## Decisión

### Bloqueantes
Los casos de prueba de cada uno están en `pruebas/esquema/bloqueantes.json`, y
`python -I pruebas/esquema/comparar_con_anterior.py` comprueba que fallan con el contrato anterior
(`ffe5fbc`) y pasan con este.

| Hallazgo | Estado | Cómo | Dónde |
|---|---|---|---|
| H-01 revertir dejaba claves | resuelto | `clave_existia` + `ancestro_existente`; al revertir se borran las claves creadas que estén vacías, y las que no se reintentan (`claves_restantes`) | ADR 0007, `previo_registro`, R-RSP-PREVIO-EXISTIA, R-RSP-ANCESTRO |
| H-02 HKCU y permisos | resuelto, distinto de R | `alcance` = a quién afecta; `colmena` y `destino` = dónde se escribe. HKCU es siempre usuario y va a `HKU\<SID>` | ADR 0005, R-ALC-REG-HKCU, R-RSP-OBJ-DESTINO |
| H-03 el respaldo no contaba los fallos | resuelto, distinto de R | sin captura no se aplica; `omitido` = no se intentó escribir, `fallido` = se intentó y se puede revertir; `reversiones[]` con error y cuenta. No hacen falta `captura` ni `se_intento_escribir`: se deducen | ADR 0007, R-RSP-CAPTURA, R-RSP-ERROR, R-RSP-REVERSION |
| H-04 respaldo no autocontenido | resuelto para `registro` | la entrada copia `estrategia`, `requiere`, `valor` y `tipo_dato`; campos exigidos por acción | ADR 0007, R-RSP-REG-*, R-RSP-ENTRADA. Los demás tipos, en su rebanada |
| H-05 "ausente" era ambiguo | resuelto | al eliminar, ausente = `aplicado`; columna "no aplicable si" por fila | ADR 0004 |
| H-06 EXPAND_SZ y DWORD | resuelto | sin expandir y sin signo | ADR 0004, R-VALOR-COHERENCIA |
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
| H-16 appx | diferido: rebanada de appx (etapa 3) | propuesta de R: `aprovisionado` solo para imagen y todos los usuarios, `paquetes[]`, `patron` como alternativa a `nombre`, reinstalar solo desde la cuenta del usuario | tipo provisional |
| H-17 servicios | diferido: rebanada de servicios (etapa 3) | propuesta de R: API primero y registro si está protegido; `establecer_inicio` no detiene; instancias que ya no existen se ignoran. La columna "aplicar" ya está para `registro` | tipo provisional |
| H-18 comandos | diferido: rebanada de comandos (etapa 3) | propuesta de R: proceso hijo 5.1 de 64 bits, `-NoProfile -NonInteractive`, código de salida 0/1/otro, tiempo límite escrito | tipo provisional |
| H-19 otros tipos | diferido: rebanada de cada tipo (etapa 3) | características y capacidades: los estados pendientes cuentan como aplicados; firewall: crear y eliminar solo `OptimizerRebuild-*`; hosts: copia y hash del archivo; archivo: formato de la copia de carpetas | tipos provisionales |
| H-20 dominio, MDM, Server Core | resuelto | `administracion {dominio, mdm}` e `instalacion`, con su API | ADR 0006, `respaldo.entorno` |
| H-21 manifiesto | resuelto | ADR propio | ADR 0012, R-MAN-* |
| H-22 RF-13 sin regla | resuelto | sin clases `*_copiado` ni `pendiente_licencia`; todo `comando` lleva `codigo_propio`; las fuentes salen de los estados de E | ADR 0010, R-PROC-CLASE, R-PROC-CODIGO-PROPIO, R-PROC-PROYECTO |
| H-23 dos ids para un cambio | resuelto para `registro` | una sola forma de escribirlo. `hosts` como `archivo` se ve en su rebanada | ADR 0003, R-REG-FORMA-UNICA, R-REG-HKU, R-REG-TIPO-ESPECIFICO |
| H-24 borrar `C:` | diferido: rebanada de archivos (etapa 3) | propuesta de R: lista cerrada de variables, al menos un segmento después de la raíz, sin `X:\Users\…` | tipo provisional |
| H-25 límites de JSON | resuelto | 25 niveles, sin nulos, releer el respaldo; tabla de trampas para los motores | ADR 0001, ADR 0007, ARQUITECTURA, R-COM-ARBOL-NIVELES |
| H-26 vectores de id | resuelto | 5 casos difíciles; los motores no recalculan ids | ADR 0003, `nucleos_dificiles.json` |
| H-27 huecos de validación | resuelto, salvo un punto | máximo de QWORD, `completo` sin pendientes, tipos REG raros no se aplican, ejemplo de comando cambiado. `puertos_remotos` sin protocolo: rebanada de firewall | R-VALOR-COHERENCIA, R-RSP-COMPLETO, ADR 0007 |
| H-28 mutex, plurales, llaves | resuelto | acceso denegado = ocupado; regla de plural de `es`; llaves dobles | ADR 0007, ADR 0009, R-I18N-MARCADOR |

Los diferidos son seguros: el manifiesto no publica tipos provisionales (R-MAN-PROVISIONAL).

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
  cambiar quién puede escribir. Con permisos propios no se aplica (ADR 0007). Se revisa en T-011.
- **`%ProgramData%` deja crear carpetas a cualquier usuario**: alguien podría crear antes la raíz de
  respaldos. Por eso se comprueba en lugar de suponer que es nuestra (ADR 0007).

## Alternativas
- Responder cada hallazgo en el documento que cambia, sin una tabla: no permite ver qué falta. Descartado.

## Consecuencias
- Quien abra la rebanada de un tipo empieza por las filas diferidas de esta tabla.
- Si R encuentra algo más, se corrige dentro de 1.0.0 mientras siga candidato, y se agrega acá.
