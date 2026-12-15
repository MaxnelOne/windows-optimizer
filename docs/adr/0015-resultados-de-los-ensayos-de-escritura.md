# 0015. Resultados de los ensayos de escritura

Estado: aceptado (T-009a; OK del usuario el 2026-12-15, P-21). Incorpora D-15 y D-16. El texto que obliga a los motores está en los ADR 0004, 0007 y
0011; acá queda de dónde sale.

## Contexto
El contrato se escribió sin poder escribir en Windows (P-14). La sesión D probó en una máquina virtual lo que el ADR
0013 dejó pendiente: 155 casos, dos corridas idénticas, en Windows 11 26100 y PowerShell 5.1
(`pruebas/laboratorio/ENSAYOS.md`). Ningún ensayo contradice los esquemas. Uno contradice una cuenta, y el resto
muestra cuidados que, sin escribirlos, llevan a un motor a fallar sin avisar.

## Decisión

| Hallazgo | Qué se decidió | Dónde |
|---|---|---|
| H1 un nulo de más al escribir ciertos textos | dos bytes `ff` después de los datos | ADR 0004 |
| H2 borrar una clave con las funciones comunes daña el destino de un enlace | `REG_OPTION_OPEN_LINK` + `NtDeleteKey`, nivel por nivel, también para las claves vacías | ADR 0004, ADR 0007 |
| H3 Windows repone una copia dañada sin avisar | hash obligatorio, comprobado antes de borrar y antes de reponer (`eliminar_clave`, provisional) | ADR 0007 |
| H4 aplicar con lo justo deja sin poder revertir | para aplicar se pide también lo de revertir todo (D-15). Revertir no cambia | ADR 0007, `espacio.json` |
| H5 una cuenta común puede impedir que se aplique | no se borra ni se toma nada ajeno; el aviso dice qué lo impide y cómo resolverlo (D-16) | ADR 0007, `ui.bloqueo.*` |
| H6 el mutex no siempre avisa de un corte | buscar un `en_curso` siempre al abrir | ADR 0007, ADR 0011 |
| H6 más de 32 niveles, permisos heredados, volátiles, hashes de dos copias | precisiones | ADR 0004, ADR 0007 |

**Puntos 7, 8 y 9 de T-004 (ADR 0014), contra los ensayos 5 a 7:**
- 7, confirmado: en los 6 cortes anteriores al primer reemplazo no había cambios. D proponía borrar toda carpeta sin
  `respaldo.json`. Se mantiene la excepción: si el temporal está entero, se recupera. D lo probó después en la VM con
  su mini motor, armando a mano lo que dejaría el corte; en T-009 se repite con el motor real. Los ensayos matan el
  proceso, no cortan la luz, y un corte real podría perder el cambio de nombre con cambios ya hechos. Recuperarlo de más solo
  agrega un aviso; borrarlo de más pierde el estado previo.
- 8, confirmado: un corte al revertir, o entre cerrar y borrar la reserva, deja `completo` con `reserva.bin`. Se
  limpia sea cual sea el `estado`.
- 9: los ensayos no probaron un respaldo ilegible.

**Versión: sigue 1.0.0.** No cambian esquemas, documentos ni el significado de un dato. D-15 hace que un motor se
niegue a aplicar en casos en los que antes podía; hoy no hay ningún motor publicado.

## Alternativas
- **H4, no contar al revertir el archivo que ya existe**: relaja la comprobación de D-10. Descartado.
- **H4, sumar solo el tamaño del respaldo**: no cubre los intentos ni las `claves_restantes`, que recién aparecen al
  revertir, ni lo que Windows redondea. Descartado.
- **H5, que el programa borre la carpeta o tome posesión**: es administrador, y puede haber un enlace o datos de otra
  persona. Descartado (D-16).
- **X-01, leer todo con el privilegio de copia de seguridad**: funciona, pero también abre los secretos del equipo
  (`SAM`, `SECURITY`) y no hace falta para lo congelado. No se adopta.

## Consecuencias
- Con 25 cambios se piden unos 33 MiB libres en lugar de 17.
- **Sigue sin probar**: corte de luz real, cartel de UAC y paso del SID a través de él, PowerShell 7 y C# escribiendo,
  Defender activo, y un respaldo ilegible.
