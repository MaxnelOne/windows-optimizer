# Vectores de los átomos reales

Generados por `python -I herramientas/contrato/vectores_catalogo.py`: no se editan a mano. Se regeneran cada vez
que cambia `catalogo/atomos/` o `catalogo/agrupacion/`; `python -I pruebas/esquema/correr.py` falla si quedaron viejos.

El formato es el de [`../contrato/README.md`](../contrato/README.md), así que los motores los corren con el mismo
código. El nombre de cada átomo es su id.

| Archivo | Qué prueba |
|---|---|
| `deteccion.json` | por átomo: ya aplicado, otro dato, otro tipo, valor ausente, clave ausente, y aplicado solo en la cuenta con la que se elevó (no cuenta: ADR 0005) |
| `ida-y-vuelta.json` | por átomo: aplicar y revertir desde cada uno de esos estados deja el registro igual |
| `sesion.json` | todo el catálogo en un solo plan, sobre otros valores y sobre un perfil vacío |
| `filtro.json` | los dos lados de cada límite de build del catálogo, todas las ediciones, arquitectura y usuario destino. Hoy ningún átomo real pide edición ni arquitectura: sus dos lados están en `../contrato/filtro.json` |
| `plan.json` | de las características elegidas al plan, con la agrupación real: cada una sola, cada tema, todas, las dos búsquedas juntas (conflicto) y una por vez, en otro orden de elección, y en un build en el que varias no se muestran |
