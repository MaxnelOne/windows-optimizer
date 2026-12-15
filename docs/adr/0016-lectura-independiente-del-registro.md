# 0016. Confirmar el registro con una lectura de otro proceso

Estado: propuesto (T-008c). Regla decidida por la orquestadora a partir de M2-01.

## Contexto
Un proceso abierto desde una aplicación empaquetada (MSIX) puede ver una copia privada del registro del usuario.
El motor escribe y relee en esa copia, así que confirma cambios que Windows no recibió, y da por revertido lo que
sigue cambiado (M2-01 en `docs/revisiones/T-010-parte-2.md`).

## Decisión
**Lectura independiente**: la que hace otro proceso, que no hereda la vista del programa. Es el requisito. WMI
(`StdRegProv`) es cómo lo cumple el motor PowerShell; C# puede usar otra vía.

**Al abrir**, sin simulación, se comparan los objetivos de registro del catálogo, ya resueltos, con la lectura
independiente. En simulación, solo se avisa.

| Qué pasó al abrir | Alcance | Texto |
|---|---|---|
| alguna lectura difiere | no se aplica ni se revierte nada | `ui.bloqueo.lectura_distinta` |
| la vía independiente no responde o no puede leer un objetivo que el motor sí leyó | no se aplica ni se revierte nada | `ui.bloqueo.lectura_imposible` |
| el motor no puede leer una clave | solo esa opción queda sin poder aplicarse: su detección es `desconocido` | ninguno general |

El último caso no dice nada sobre la vista del programa: no hay lectura propia para comparar, y bloquear todo por una
clave con permisos raros dejaría sin uso el resto del catálogo. Si hay de los dos, vale `lectura_distinta`.

**Después de cada escritura o borrado**, al aplicar y al revertir, además de releer se confirma con la lectura
independiente. Hace falta porque con la copia privada vacía las dos lecturas coinciden hasta la primera escritura.

| Qué pasó | Aplicar | Revertir (intento) |
|---|---|---|
| las dos lecturas confirman | `aplicado` | `revertido` |
| la independiente no coincide | `fallido` con `PROTEGIDO` | `fallido` con `PROTEGIDO` |
| la independiente no se pudo hacer | `fallido` con `ACCESO_DENEGADO` | `fallido` con `ACCESO_DENEGADO` |

Si la relectura propia ya falla, vale lo de siempre (ADR 0004) y no se frena. Al revertir se confirma siempre, también si no
hizo falta escribir.

En los dos últimos casos de la tabla **se frena todo**. `fallido` conserva `estado_previo`, así que la entrada sigue siendo
revertible; un intento `fallido` tampoco impide otro. `error.mensaje` dice que falló la lectura independiente.
- Al aplicar, las entradas `pendiente` que siguen quedan `omitido` con `ERROR_INTERNO` y ese mismo detalle, y el respaldo
  queda `incompleto`. Al revertir, las que siguen quedan sin intento.
- No hay código nuevo: la lista de códigos está congelada y estos alcanzan.

**Cómo se compara.** La lectura propia se convierte a lo que da la vía independiente, y se compara eso:
- siempre, si existen la clave y el valor, y el número de tipo;
- los datos, en la forma que da la vía para ese tipo. Lo que la vía no muestra, como los bytes después del cero final
  de un texto, no cuenta como diferencia: la relectura propia sigue comparando los bytes exactos (ADR 0004);
- si la vía no da los datos de ese tipo, alcanzan la existencia y el tipo. Con WMI (`StdRegProv`) pasa en cuatro casos:
  `REG_NONE`; un tipo que no está en la lista del contrato; un `REG_EXPAND_SZ` que tiene `%`, porque WMI lo da expandido;
  y un número o un `REG_MULTI_SZ` cuyos bytes no tienen la forma de su tipo. La lista es cerrada: en todo otro caso se
  comparan los datos;
- un error de la vía no es "no existe": es "no se pudo comparar".

## Alternativas
- Avisar sin bloquear: la persona creería revertido algo que no lo está. Descartado.
- Mirar la identidad del paquete: el proceso afectado respondió que no pertenece a ningún paquete (15700). Descartado.

## Consecuencias
- Compatible con 1.0.0: no cambia ningún esquema.
- Vectores: `vista-registro.json`, `sesion.json` y `reversion-varias.json` (los de M2-01). No cubren cómo se convierte
  cada tipo a lo que da WMI: eso lo prueba el motor.
- Sin una lectura independiente que funcione, el programa no aplica ni revierte.
- De `PENDIENTES-CONTRATO.md` de B se resolvió el 3 (ADR 0007). Quedan para después, sin frenar la 1.0.0: 1, esquemas en
  el manifiesto; 2, respaldo de una MENOR más nueva; 4, decir que "entero" incluye las reglas R-RSP-*; 5, subcarpetas
  con otro nombre, enlaces e `id` distinto. Lo que hace hoy el motor en cada uno es lo prudente.
