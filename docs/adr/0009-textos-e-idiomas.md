# 0009. Textos e idiomas: claves derivadas, espacios, plurales

Estado: aceptado (fase A1). Implementa RF-08 de `docs/REQUISITOS.md`.

## Contexto
Todo texto visible sale de claves de traducción; por ahora solo existe español; agregar un idioma
tiene que ser agregar archivos, sin tocar código. PS y C# leen los mismos archivos. Las reglas de
licencias (R2) exigen que los textos sean propios, no copiados de las fuentes.

## Decisión
- Archivos: `catalogo/i18n/<idioma>/<espacio>.json`, esquema `textos.schema.json`. Espacios:
  - `catalogo`: claves `atomo.*`, `tema.*`, `caracteristica.*`;
  - `ui`: claves `ui.*` (interfaz de los motores);
  - `error`: claves `error.<código en minúscula>` para los códigos de error comunes.
  El prefijo de cada clave tiene que coincidir con su espacio (R-I18N-ESPACIO).
- **Claves derivadas del id** (R-TXT-DERIVADA): `atomo.<id>.titulo`, `atomo.<id>.descripcion`,
  `atomo.<id>.advertencia`, `atomo.<id>.riesgo`; `tema.<id>.titulo|descripcion`;
  `caracteristica.<id>.titulo|descripcion`. Se guardan igual en el documento (campos `textos`,
  `riesgo.motivo`) para que el consumidor no tenga que construirlas, y el validador comprueba que
  coinciden.
- Un texto es una cadena con marcadores con nombre (`{objetivo}`), o un objeto de plurales
  `{"variable": "n", "formas": {"one": "…", "other": "…"}}` con categorías CLDR (`other`
  obligatoria). Prohibido armar frases concatenando textos.
- Idioma base `es`: toda clave usada existe en `es` (R-I18N-FALTA) y en el espacio `catalogo` no hay
  claves sin usar (R-I18N-HUERFANA). Otros idiomas pueden tener menos claves.
- Cadena de respaldo en los motores: idioma de la interfaz del sistema (`Get-UICulture` /
  `CultureInfo.CurrentUICulture`, primero `xx-YY`, después `xx`) → `es`.
- Números y fechas: los formatea el motor con la cultura activa, nunca el texto.

## Alternativas
- Claves libres compartidas entre átomos (`texto.desactivar_telemetria`): menos duplicación, pero
  RF-08 pide claves derivadas del id y facilita detectar huérfanas. Descartado.
- Un archivo por idioma con todos los espacios: mezcla lo que genera el pipeline (catalogo) con lo
  que escriben los motores (ui). Descartado.
- Formato .resx o .po: no lo leen igual PS 5.1 y C# sin dependencias. Descartado.

## Consecuencias
- Si cambia el id de un átomo (cambió su valor), cambian sus claves: el texto viejo queda huérfano y
  el validador lo marca; el pipeline (A2) mueve los textos junto con el átomo.
- Al cambiar el idioma base de redacción (¿neutro o rioplatense?) solo cambian los valores, no las
  claves. Queda como pregunta abierta de RF-08.
