# 0016. Confirmar el registro con una lectura de otro proceso

Estado: propuesto (T-008c), **incompleto**: faltan la implementación de referencia y los vectores.

## Contexto
Un proceso abierto desde una aplicación empaquetada (MSIX) puede ver una copia privada del registro del usuario.
El motor escribe y relee en esa copia, así que confirma cambios que Windows no recibió, y da por revertido lo que
sigue cambiado (M2-01 en `docs/revisiones/T-010-parte-2.md`).

## Decisión
**Lectura independiente**: la que hace otro proceso, que no hereda la vista del programa. Es el requisito. WMI
(`StdRegProv`) es cómo lo cumple el motor PowerShell; C# puede usar otra vía.

**Al abrir**, sin simulación, se comparan los objetivos de registro del catálogo, ya resueltos, con la lectura
independiente. Si alguno difiere o no se puede comparar, no se aplica ni se revierte nada. En simulación, solo se avisa.

**Después de cada escritura o borrado**, al aplicar y al revertir, además de releer se confirma con la lectura
independiente. Hace falta porque con la copia privada vacía las dos lecturas coinciden hasta la primera escritura.

| Qué pasó | Aplicar | Revertir (intento) |
|---|---|---|
| las dos lecturas confirman | `aplicado` | `revertido` |
| la independiente no coincide | `fallido` con `PROTEGIDO` | `fallido` con `PROTEGIDO` |
| la independiente no se pudo hacer | `fallido` con `ACCESO_DENEGADO` | `fallido` con `ACCESO_DENEGADO` |

En los dos últimos casos **se frena todo**. `fallido` conserva `estado_previo`, así que la entrada sigue siendo
revertible; un intento `fallido` tampoco impide otro. `error.mensaje` dice que falló la lectura independiente.
- Al aplicar, las entradas `pendiente` que siguen quedan `omitido` con `ERROR_INTERNO` y ese mismo detalle, y el respaldo
  queda `incompleto`. Al revertir, las que siguen quedan sin intento.
- No hay código nuevo: la lista de códigos está congelada y estos alcanzan.

**Cómo se compara.** La lectura propia se convierte a lo que da la vía independiente, y se compara eso:
- siempre, si existen la clave y el valor, y el número de tipo;
- los datos, en la forma que da la vía para ese tipo. Lo que la vía no muestra, como los bytes después del cero final
  de un texto, no cuenta como diferencia: la relectura propia sigue comparando los bytes exactos (ADR 0004);
- si la vía no da los datos de ese tipo, alcanzan la existencia y el tipo;
- un error de la vía no es "no existe": es "no se pudo comparar".

## Alternativas
- Avisar sin bloquear: la persona creería revertido algo que no lo está. Descartado.
- Mirar la identidad del paquete: el proceso afectado respondió que no pertenece a ningún paquete (15700). Descartado.

## Consecuencias
- Compatible con 1.0.0: no cambia ningún esquema.
- Sin una lectura independiente que funcione, el programa no aplica ni revierte.
