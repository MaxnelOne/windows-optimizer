# 0017. Árbol de grupos, opciones y conjuntos

Estado: propuesto (T-011). Implementa RF-17 a RF-19 y P-29 sin cambiar el esquema 1.0.0.

## Contexto
Las opciones se muestran en grupos desplegables que se marcan enteros o por partes. Todo lo de una característica o
aplicación va junto, y un conjunto que toca varias apunta a las mismas partes. `agrupacion.schema.json` está congelado.

## Decisión
**Lo que ya hay alcanza.** El motor deriva el árbol de `temas` y `caracteristicas`:

| Nodo | Qué es en los datos |
|---|---|
| **Tema** | un tema sin `padre`. No se marca |
| **Grupo** | un tema con `padre`: una característica o aplicación de Windows |
| **Opción** | una característica con átomos propios: la parte más chica que sirve por sí sola. Los átomos que solo funcionan juntos son una sola opción |
| **Conjunto** | una característica cuyos átomos son todos de otras más chicas que contiene enteras. Sus partes son esas opciones |

Una opción sin grupo cuelga de su tema: es una característica de Windows con un solo cambio. Cuando aparece el segundo,
se crea el grupo. El `id` de una opción no dice dónde está ni cambia al moverla.

**Orden** dentro de un tema: opciones sueltas, conjuntos y grupos. Temas y grupos, por `orden` e id;
opciones y conjuntos, por id o por su `orden` si lo traen (ADR 0018). El plan no usa el orden de las opciones (ADR 0011).

**Selección**: es una lista de **opciones**. Un conjunto nunca entra en ella: marcarlo marca sus partes, que por eso se
ven marcadas en los dos lugares y se aplican una vez. El plan es la unión de las opciones marcadas (ADR 0011).

**Se excluyen** dos opciones si un átomo de una está en `conflictos` con uno de la otra.

**Tocar un nodo:**
- Una opción: se marca o se desmarca. Al marcarla se desmarcan las que excluye, y se avisa cuáles.
- Un grupo o un conjunto: marca todas sus partes visibles, salvo las que excluyen a otra visible del mismo nodo o a una
  ya marcada. Si no hay nada más que marcar y tenía algo marcado, desmarca todas. Si quedan partes por elegir a mano, se
  avisa cuáles: nunca se elige por la persona.

**Estado** de un grupo o conjunto: `nada`, `en_parte` o `completo`. Es `completo` si no queda ninguna parte visible que se
pueda marcar sin sacar otra; así, un grupo con opciones que se excluyen se completa al elegir una.
**Aplicadas**: partes visibles con todos sus átomos visibles detectados como `aplicado`.

**Ocultas** (RF-19): `mostrar_irreversibles` del filtro es el interruptor "Opciones avanzadas" y arranca apagado.
- Solo se cuentan las que se ocultan por ser irreversibles, no las de otra versión o edición.
- El grupo dice cuántas tiene. Uno sin partes visibles no aparece, y las suyas se suman en el tema.
- Una opción que se oculta deja de estar marcada.

**Reglas del catálogo publicado** (las exige el validador, no los motores): un grupo no contiene grupos; tiene dos
opciones o más; va después de su tema y antes del siguiente; un átomo está en una sola opción; un conjunto es
`los_compatibles`, cuelga de un tema y no tiene átomos propios. El título de una opción se entiende sin leer el del
grupo, porque también se ve dentro de un conjunto.

**Categorías sin repetir** (P-36): dos categorías cualesquiera, sean temas, grupos o conjuntos, no pueden ser casi lo mismo:
compartir al menos el 80 % de las opciones de las dos. Un tema cuenta las suyas y las de sus grupos.
- Una misma opción puede verse en más de una categoría si tiene relación real con ellas: es el mismo id, con el mismo
  nombre, y se marca y se aplica una vez. Hoy eso solo lo hace un conjunto.
- Las partes de un conjunto son de dos grupos o más (las opciones sueltas de un tema cuentan como uno).
- Si marcar un grupo entero tiene un sentido claro, lo dice el título del grupo, y su descripción avisa qué más se pierde.

**Títulos como pregunta de sí o no** (RF-21, P-38): el título dice qué hace el programa si se responde Sí. Se guarda sin
signos; el motor agrega `¿ ?` en la lista y lo usa tal cual en el plan.
- Empieza con un verbo en infinitivo de una lista cerrada (`VERBOS`, en `semantica.py`), siempre con el mismo sentido:
  Desactivar, deja de funcionar; Bloquear, se impide; Ocultar, un elemento de la pantalla deja de verse; Quitar, un aviso,
  una sugerencia o un efecto deja de aparecer; Limitar, sigue con menos; Activar, Mostrar y otros, lo que dicen.
- No lleva no, sin, ni, nunca, nada, nadie, ningún, tampoco, jamás, excepto ni salvo, con o sin tilde. Tampoco da vuelta el
  sentido: ni «Quitar el bloqueo de…», ni «Mantener desactivada…», ni dos verbos. Un verbo solo no alcanza. Vale también para los átomos. Los nombres de tema y grupo
  tampoco niegan; llevan verbo solo si responder Sí a todo el grupo tiene un único sentido.
- No hay dos opciones con el mismo título, ni dos temas, sin mirar mayúsculas ni tildes.
- No promete más de lo que hace el cambio. La descripción cuenta el resultado de responder Sí.

**Opciones que se incluyen**: si una hace también lo que hace otra, su descripción lo dice y nombra a la otra. Si hacen lo
mismo, queda una. Esto se revisa a mano: depende de qué hace cada valor en Windows y no de sus átomos.

Vectores: `arbol.json`, con el árbol para una selección y lo que pasa al tocar un nodo.

## Alternativas
- Un campo `grupo` o `partes` en el esquema: sería una MENOR para algo que ya se puede deducir. Descartado.
- Dejar el conjunto en la selección: con una parte oculta daría un plan distinto del de sus partes. Descartado.
- Permitir dos marcadas que se excluyen y frenar al confirmar: el error aparece tarde. El plan igual lo rechaza.

## Consecuencias
- Dos conjuntos con las mismas partes, o una opción que contiene los átomos de otra, no se pueden expresar; el validador lo frena.
- El catálogo quedó sin conjuntos: los cuatro que tenía repetían un grupo. Los motores los siguen admitiendo (`arbol.json`).
- Las características que ya había siguen valiendo sin cambios.
