# Medición de la 0.4: apertura y reversión

Qué se comparó: `0722b54` (la 0.3.0 publicada) contra `286ec61` (la base del motor de la 0.4: índice de `Update-Restantes`
y apertura de T-018), cada uno exportado con `git archive`, con el mismo catálogo de la 0.3 (299 opciones, 268 visibles).
Medido el 2026-12-22.

Equipo: portátil con Intel Core i7-9750H (6 núcleos, 12 hilos) y 16 GB, Windows 11 Pro 26300, Windows PowerShell
5.1.26100.10248 y PowerShell 7.7.1. Durante la medición había dos máquinas virtuales de Hyper-V prendidas. La carga de CPU
de fondo está anotada al empezar cada corrida, en la columna `carga_cpu_al_empezar`.

Cómo: `correr10.ps1` hace 10 corridas alternadas (antes, después; después, antes; ...), cada una en un proceso nuevo, en 5.1
y en 7. Cada corrida ya es una mediana:
- `medir-apertura.ps1`: mediana de 5 en el mismo proceso. "Leer el equipo" es crear el App como al abrir; "la lista" es
  armar la pantalla principal en 120 × 40.
- `medir-revertir.ps1`: mediana de 3 en el mismo proceso, con el caso 0 de `catalogo/sesion.json` (333 átomos), registro y
  equipo simulados. En las 40 corridas el registro terminó igual al de partida.

Los datos, valor por valor, están en `apertura10.tsv` y `revertir10.tsv`.

## Resultados (milisegundos: mediana de las 10 corridas, entre paréntesis el rango)

| | PowerShell | 0722b54 | 286ec61 | Cambio |
|---|---|---|---|---|
| Leer el equipo | 5.1 | 1459 (1235–2010) | 1143 (1046–1479) | −22 % |
| Armar la lista | 5.1 | 1112 (831–1359) | 634 (572–1231) | −43 % |
| Leer el equipo | 7 | 610 (544–861) | 512 (369–694) | −16 % |
| Armar la lista | 7 | 505 (450–591) | 256 (198–381) | −49 % |
| Aplicar 333 átomos | 5.1 | 5193 (4507–8513) | 5163 (4635–7626) | sin cambio |
| Revertir 333 átomos | 5.1 | 16009 (14723–25851) | 5478 (4619–8345) | −66 % |
| Aplicar 333 átomos | 7 | 6345 (5718–8197) | 6521 (5738–9257) | sin cambio |
| Revertir 333 átomos | 7 | 8628 (7978–11002) | 7306 (6721–10566) | −15 % |

Carga de fondo al empezar: apertura, mediana 49 % (de 3 a 74 %); reversión, mediana 36 % (de 2 a 83 %).

Abrir (leer el equipo y armar la lista) baja un 31 % en las dos versiones: de 2571 a 1777 ms en 5.1 y de 1115 a 768 ms en 7.

## Qué reemplaza
- "Revertir pasa de 21,7 a 8,7 s" salió de una sola corrida por versión (mediana de 3, en 5.1). Esta medición da 16,0 → 5,5 s
  en 5.1 y 8,6 → 7,3 s en 7.
- "La apertura no mejora" salió de una sola corrida por versión con la CPU al 41 %: el ruido tapaba la diferencia.
- R midió otra cosa (`docs/revisiones/`): 12 equipos, marcando cada grupo y con el detalle completo, sobre `8be8f9d` contra su
  base anterior a la 0.3. Por eso da 26 % y 43 %.

## Para repetirla

```powershell
git archive 0722b54 | tar -x -C <antes>
git archive 286ec61 | tar -x -C <despues>
powershell -File pruebas\pester\mediciones\0.4\correr10.ps1 pruebas\pester\mediciones\0.4\medir-apertura.ps1 <antes> <despues> apertura.tsv
powershell -File pruebas\pester\mediciones\0.4\correr10.ps1 pruebas\pester\mediciones\0.4\medir-revertir.ps1 <antes> <despues> revertir.tsv
```
