# Aviso de licencias y atribución

## Qué es este repositorio

Este proyecto **no inventa** optimizaciones de Windows: **extrae, unifica y documenta** ajustes
que ya publicaron 15 proyectos de código abierto. Es una **agregación con fines personales y
educativos**. El mérito de cada ajuste es de su proyecto de origen (ver la lista completa más
abajo y en el `README.md`).

## Por qué no tiene una única licencia

Los 15 proyectos de origen usan licencias que **son incompatibles entre sí** para una
redistribución combinada:

- **Copyleft fuerte:** privacy.sexy es **AGPL-3.0**; Atlas OS, Optimizer y BleachBit son
  **GPL-3.0**. El copyleft exige que la obra derivada se publique bajo la misma licencia y
  **prohíbe agregar restricciones**.
- **No comercial:** el playbook de ReviOS es **CC BY-NC-SA 4.0**, que **prohíbe el uso comercial**
  y exige *ShareAlike*. La cláusula "no comercial" es **incompatible con GPL/AGPL** (que no
  permiten esa restricción extra).
- **Sin licencia:** tiny11builder **no declara licencia** (por defecto, todos los derechos
  reservados). HoneCtrl no tiene una licencia confirmada.
- Permisivas (MIT, Beer-Ware): el resto. Son compatibles hacia copyleft, pero no resuelven lo
  anterior.

No existe una licencia OSI (MIT, GPL, Apache, etc.) ni una Creative Commons única que satisfaga
todas a la vez. Por eso este repositorio **no se ofrece como "código abierto" bajo una sola
licencia**.

## Cómo se publica

**Source-available, para uso personal y educativo, sin fines comerciales.** Al usarlo o
redistribuirlo, respetá la licencia de cada proyecto de origen (tabla de abajo) y, por la
presencia de material **no comercial**, no lo uses con fines comerciales.

Naturaleza del contenido:

- Los **valores de registro, servicios y tareas** son hechos sobre el funcionamiento de Windows
  (una clave y su valor no son obra creativa) y, en general, no están sujetos a copyright.
- El **texto de las descripciones** y el **código** provienen de cada proyecto y conservan su
  licencia original.
- El **código propio de este repositorio** (los scripts de `herramientas/` y `script/` escritos
  para este proyecto, y la documentación en `README.md`) se ofrece bajo los mismos términos:
  uso personal/educativo, no comercial.

## Licencias de los proyectos de origen (verificadas en diciembre de 2026)

| Proyecto | Licencia | Repositorio |
|---|---|---|
| privacy.sexy | AGPL-3.0 | https://github.com/undergroundwires/privacy.sexy |
| Atlas OS | GPL-3.0 | https://github.com/Atlas-OS/Atlas |
| Sophia Script for Windows | MIT | https://github.com/farag2/Sophia-Script-for-Windows |
| Optimizer | GPL-3.0 | https://github.com/hellzerg/optimizer |
| Win11Debloat | MIT | https://github.com/Raphire/Win11Debloat |
| BleachBit | GPL-3.0 | https://github.com/bleachbit/bleachbit |
| WinUtil (Chris Titus Tech) | MIT | https://github.com/ChrisTitusTech/winutil |
| BloatyNosy | MIT | https://github.com/builtbybel/bloatynosy |
| ThisIsWin11 | MIT | https://github.com/builtbybel/ThisIsWin11 |
| ReviOS (playbook) | CC BY-NC-SA 4.0 (no comercial) | https://github.com/meetrevision/playbook |
| xd-AntiSpy | MIT | https://github.com/builtbybel/xd-AntiSpy |
| Debloat-Windows-10 | Beer-Ware (Revisión 42) | https://github.com/W4RH4WK/Debloat-Windows-10 |
| Windows10Debloater | MIT | https://github.com/Sycnex/Windows10Debloater |
| tiny11builder | sin licencia (todos los derechos reservados) | https://github.com/ntdevlabs/tiny11builder |
| HoneCtrl | no confirmada | https://github.com/auraside/HoneCtrl |

### Casos a tener en cuenta

- **tiny11builder** (3 entradas) y **HoneCtrl** (2 entradas) no tienen una licencia clara que
  permita redistribuir su contenido. Lo que se tomó de ellos son datos de registro (hechos). Si
  querés ser estricto, se pueden quitar del catálogo sin afectar al resto.
- **ReviOS** (53 entradas) es no comercial: su presencia es la razón principal por la que todo el
  conjunto debe tratarse como **no comercial**.

## Sin afiliación

Este proyecto **no está afiliado ni respaldado** por ninguno de los proyectos listados ni por
Microsoft. Todas las marcas pertenecen a sus respectivos dueños.

## Sin garantía

El software se entrega "tal cual", sin garantía de ningún tipo. Los ajustes modifican el sistema
operativo; usalos bajo tu propia responsabilidad y probá en una máquina virtual antes de aplicarlos
en un equipo real.
