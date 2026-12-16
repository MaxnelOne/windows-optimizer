# 0018. Orden de las opciones en pantalla

Estado: propuesto (T-011). Contrato **1.1.0**, primera versión MENOR (ADR 0008).

## Contexto
En 1.0.0 solo los temas tienen `orden`; las opciones de un grupo se muestran por id. El resultado parece arbitrario:
Documentos, Imágenes y Videos quedan separados, y la opción que incluye a las demás puede ir última.

## Decisión
Una característica puede traer `orden`, un entero desde 0. **Solo cambia la pantalla.**

- Dentro de un tema o grupo, las opciones van por `orden`. Los empates se resuelven por id.
- Las que no traen `orden` van después de las que sí, por id. `0` es un orden como cualquiera, no es lo mismo que no traerlo.
- Los conjuntos de un tema siguen la misma regla entre ellos. Se mantiene opciones sueltas, conjuntos y grupos (ADR 0017).
- Las partes de un grupo o conjunto van por tema y después por `orden`; las que hay que `elegir` a mano, también.
- `desmarcadas` y `marcadas` siguen por id.

**No cambia nada más**: el plan, el respaldo, la aplicación y la reversión usan la clave del ADR 0011, que no mira este
campo. El archivo sigue ordenado por id (R-ORDEN).

**Un motor 1.0.0 con un catálogo 1.1.0** lo abre, porque la MAYOR es la misma, e ignora `orden`, como toda clave
desconocida fuera de un campo crítico. Muestra las opciones por id, como siempre, y arma el mismo plan. Un motor 1.1.0 con
un catálogo 1.0.0 no encuentra ningún `orden` y también muestra por id.

**En el catálogo publicado** (lo exige el validador, no los motores): si una opción trae `orden`, lo traen todas, sin
empates dentro de un tema. Primero va la que incluye a otras; después, juntas las parecidas y las que se excluyen; y dentro
de eso, lo más conocido primero. Los valores van de 10 en 10, para poder intercalar.

Vector: `arbol-orden.json`. `arbol.json` no cambia y sigue valiendo.

## Alternativas
- Que `orden` cambie también el plan: mover una opción en pantalla cambiaría la secuencia, el respaldo y los vectores. Descartado.
- Poner el orden en el id: los ids no cambian al mover una opción (ADR 0017). Descartado.
- Que el orden sea la posición en el archivo: cambia R-ORDEN, que está congelada. Descartado.

## Consecuencias
- Todos los esquemas suben a 1.1.0; lo único que se agrega es este campo. La etiqueta `contrato-1.0.0` no se toca.
- La pantalla y el plan pueden ir en distinto orden. No molesta: el plan se muestra completo antes de confirmar.
