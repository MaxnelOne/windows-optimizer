# 0009. Textos e idiomas: claves derivadas, espacios, plurales

Estado: aceptado (A1), actualizado en T-004 (H-28, S-02). Implementa RF-08 de `docs/REQUISITOS.md`.

## Contexto
Todo texto visible sale de claves de traducción; por ahora solo existe español; agregar un idioma
tiene que ser agregar archivos, sin tocar código. PS y C# leen los mismos archivos. Las reglas de
licencias exigen que los textos sean propios, no copiados de las fuentes.

## Decisión
- Archivos: `catalogo/i18n/<idioma>/<espacio>.json`, esquema `textos.schema.json`. Espacios:
  - `catalogo`: claves `atomo.*`, `tema.*`, `caracteristica.*`;
  - `ui`: claves `ui.*` (interfaz de los motores);
  - `error`: claves `error.<código en minúscula>` para los códigos de error comunes.
  El prefijo de cada clave tiene que coincidir con su espacio (R-I18N-ESPACIO).
- **Claves derivadas del id**. No se guardan en el átomo ni en la agrupación: el consumidor las arma.

  | Clave | Cuándo existe |
  |---|---|
  | `atomo.<id>.titulo`, `atomo.<id>.descripcion` | siempre |
  | `atomo.<id>.riesgo` | siempre con riesgo medio o alto |
  | `atomo.<id>.advertencia` | opcional: se muestra si la clave existe |
  | `tema.<id>.titulo`, `caracteristica.<id>.titulo`, `caracteristica.<id>.descripcion` | siempre |
  | `tema.<id>.descripcion` | opcional |
- `error.json` tiene exactamente un texto por código de error, y `ui.json`, uno `ui.filtro.<motivo>` por
  motivo del filtro (R-I18N-LISTAS).
- Un texto es una cadena con marcadores con nombre (`{objetivo}`), o un objeto de plurales
  `{"variable": "n", "formas": {"one": "…", "other": "…"}}` con categorías CLDR (`other`
  obligatoria). Prohibido armar frases concatenando textos.
- Ni PowerShell 5.1 ni .NET eligen la categoría solos. En `es`: n = 1 → `one`; cualquier otro → `other`.
  Cada idioma nuevo escribe su regla acá. Si falta la forma, se usa `other`.
- Una llave literal se escribe doble: `{{` y `}}` (R-I18N-MARCADOR). Un marcador sin valor se muestra
  tal cual, nunca vacío.
- Idioma base `es`: toda clave obligatoria existe en `es` (R-I18N-FALTA) y en el espacio `catalogo` no hay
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
