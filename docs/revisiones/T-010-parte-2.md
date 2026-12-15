# T-010, parte 2: motor PowerShell y consola (T-008 y T-008b)

**Avance, revisión sin terminar.** Objeto: `claude/competent-fermat-540e70` en `e43c439`.

- Ejecutado: 3300 secuencias al azar en memoria (aplicar, cortar, revertir en parte, revertir todo), 5.1 y 7: 0 pérdidas.
- Confirmado: un respaldo ilegible que no se eligió igual se pisa (`motor/operaciones.ps1:177`).
- Confirmado: la pantalla de confirmar no muestra los riesgos (`interfaz/consola.ps1:144-160`).
- Confirmado: un proceso hijo de una app empaquetada no tiene identidad de paquete y aun así lee otro registro.
- Falta: alteraciones del motor y ensayo de MSIX en la VM.
