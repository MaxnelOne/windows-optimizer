"""Agrupa las opciones de privacidad que hacen lo mismo en distintos proyectos.

Cada grupo es un "tema" con un título en español y un solo interruptor; adentro quedan
las opciones originales. Orden de asignación:
  1. Paquetes de un proyecto que tocan muchos temas a la vez: quedan solos, en su sección.
  2. Reglas por tema (Recall, Ubicación, Copilot...), sobre el id, el nombre y la descripción.
  3. El resto se agrupa si toca casi las mismas claves que otra opción.
Dentro de un grupo, si dos opciones escriben valores distintos en el mismo lugar,
se usa el valor de la mayoría para que el interruptor del tema no se contradiga.
"""
import re, collections

# Componentes cuya desinstalación se nota en el día a día (perdés una app o la
# sincronización de cuentas). Van a una sección aparte, separada de las quitas inocuas,
# para que marcar "toda la sección" de desinstalaciones no se los lleve puestos.
RIESGO_MEDIO = {
    'microsoft.windowscamera',             # app Cámara
    'microsoft.windowscommunicationsapps', # Correo y Calendario
    'microsoftwindows.crossdevice',        # Vincular al teléfono / Cross Device
    'onecoreuap.onesync',                  # sincronización de Correo/Calendario/Contactos
}
SEC_QUITAR = 'Desinstalar apps y componentes (no se deshace)'
SEC_QUITAR_RIESGO = 'Desinstalar apps que usás a diario (riesgo medio, se reinstalan)'

PAQUETES = {
    'winutil__telemetry_disable', 'optimizer__enhance_privacy', 'playbook__configure_privacy',
    'playbook__configure_privacy_content_delivery_manager', 'playbook__configure_privacy_cloud_content',
    'playbook__configure_privacy_data_collection', 'win11debloat__disable_telemetry_tracking_targeted_ads',
    'win11debloat__disable_tips_tricks_suggested_content_throughout_windows', 'optimizer__disable_telemetry_services',
    'optimizer__disable_start_menu_ads', 'optimizer__disable_cortana', 'atlas__configure_app_permissions',
}

# (sección, título, expresión). Se evalúan en orden; gana la primera que coincide.
RECURSOS = [
    ('camera|webcam|c[aá]mara', 'la cámara'), ('microphone|micr[oó]fono', 'el micrófono'),
    ('contact', 'los contactos'), ('calendar|calendario|appointment', 'el calendario'),
    ('call.?history|historial de llamadas', 'el historial de llamadas'), ('phone.?call|llamadas tel', 'las llamadas'),
    (r'\bemail|correo', 'el correo'), ('messag|mensaj|sms|chat', 'los mensajes'),
    ('radio', 'las radios (Bluetooth, Wi-Fi)'), ('notification|notificaci', 'las notificaciones'),
    ('account.?info|informaci[oó]n de (la )?cuenta|nombre y foto', 'la información de la cuenta'),
    ('document', 'los documentos'), ('picture|im[aá]genes', 'las imágenes'), ('video', 'los videos'),
    ('file.?system|sistema de archivos', 'el sistema de archivos'), ('motion|movimiento', 'el movimiento'),
    ('eye.?track|seguimiento ocular', 'el seguimiento ocular'), ('voice.?activ|activaci[oó]n por voz', 'la activación por voz'),
    ('screen.?capture|captura de pantalla|graphics.?capture', 'la captura de pantalla'),
    ('task', 'las tareas'), ('diagnostic.?info|informaci[oó]n de diagn', 'la información de diagnóstico'),
    ('trusted.?device|dispositivos de confianza', 'los dispositivos de confianza'),
    ('unpaired|sin emparejar|sync.?with.?devices', 'los dispositivos sin emparejar'),
    ('spatial|perception|percepci[oó]n espacial', 'la percepción espacial'),
    ('human.?presence|presencia', 'el sensor de presencia'), ('background|segundo plano', 'el segundo plano'),
    ('cellular|datos m[oó]viles', 'los datos móviles'), ('music|m[uú]sica', 'la música'),
    ('download|descargas', 'las descargas'),
]

TEMAS = [
    ('Inteligencia artificial', 'Recall (capturas de lo que hacés)', r'recall'),
    ('Inteligencia artificial', 'Click to Do', r'click.?to.?do'),
    ('Inteligencia artificial', 'Copilot', r'copilot'),
    ('Inteligencia artificial', 'IA en el Bloc de notas', r'notepad|bloc de notas'),
    ('Inteligencia artificial', 'IA en Paint', r'\bpaint\b'),
    ('Inteligencia artificial', 'IA en Edge', r'edge.*\bai\b|\bai\b.*edge|ia en edge|ia de edge'),
    ('Inteligencia artificial', 'IA en Chrome', r'chrome.*\bai\b|\bai\b.*chrome|ia en chrome|ia de chrome'),
    ('Inteligencia artificial', 'Agente de IA en Configuración', r'settings.?ai.?agent|agente de ia'),
    ('Inteligencia artificial', 'Componentes de IA de Windows', r'windows.?ai|wsaifabric|\bai\b.*features|funciones de ia'),
    ('Navegadores', 'Edge', r'\bedge\b|msedge'),
    ('Navegadores', 'Chrome', r'chrome'),
    ('Navegadores', 'Firefox', r'firefox|mozilla'),
    ('Programas', 'Office', r'office|outlook'),
    ('Programas', 'Visual Studio y VS Code', r'visual.?studio|vs.?code|vscode'),
    ('Programas', 'NVIDIA', r'nvidia'),
    ('Programas', 'PowerShell y .NET', r'powershell|dotnet|\.net\b'),
    ('Programas', 'Media Player', r'media.?player'),
    ('Programas', 'CCleaner', r'ccleaner'),
    ('Ubicación y dispositivo', 'Encontrar mi dispositivo', r'find.?my.?device|encontrar mi dispositivo'),
    ('Ubicación y dispositivo', 'Ubicación', r'locat|ubicaci|geoloc|lfsvc'),
    ('Ubicación y dispositivo', 'Sensores', r'sensor'),
    ('Telemetría', 'Nivel de datos de diagnóstico (telemetría)', r'allowtelemetry|diagnostic.?data.?level|nivel de (los )?datos de diagn'),
    ('Telemetría', 'Servicio de telemetría (DiagTrack)', r'diagtrack|connected.?user.?experiences'),
    ('Telemetría', 'Informe de errores de Windows', r'error.?report|wersvc|wercplsupport|informe de errores'),
    ('Telemetría', 'Comentarios y encuestas (Feedback)', r'feedback|siuf|comentarios'),
    ('Telemetría', 'Programa de mejora de la experiencia (CEIP)', r'customer.?experience|ceip|sqm'),
    ('Telemetría', 'Experiencias personalizadas con datos de diagnóstico', r'tailored|experiencias personalizadas'),
    ('Telemetría', 'Historial de actividad', r'activity.?(history|feed)|publishuseractivities|historial de actividad|timeline'),
    ('Telemetría', 'Datos de escritura y entrada manuscrita', r'\bink|typing|handwriting|input.?personali|escritura|manuscrit|input.?telemetry'),
    ('Telemetría', 'Reconocimiento de voz en línea', r'speech|reconocimiento de voz'),
    ('Telemetría', 'Seguimiento de apps iniciadas y más usadas', r'track.?progs|app.?launch.?track|seguimiento de (las )?apps|m[aá]s usad|qu[eé] apps abr|cu[aá]nto us[aá]s'),
    ('Telemetría', 'Telemetría de compatibilidad de apps', r'compat|appraiser|\bait\b|aitagent|programdataupdater|marebackup|startupapptask|impacto de aplicaciones'),
    ('Telemetría', 'Telemetría de Windows Server', r'server'),
    ('Telemetría', 'Inventario del equipo (Device Census)', r'census|inventor|tarea .device'),
    ('Ubicación y dispositivo', 'Biometría (Windows Hello)', r'biometr'),
    ('Otros ajustes de privacidad', 'Carpetas de "Este equipo" en el Explorador', r'this.?pc|este equipo'),
    ('Telemetría', 'Telemetría de Defender y SmartScreen', r'defender|smartscreen|malicious.?software|\bmsrt\b'),
    ('Telemetría', 'Registros de diagnóstico (Autologger)', r'autologger|diagnostic.?tracing|\betw\b'),
    ('Publicidad y sugerencias', 'ID de publicidad', r'advertising.?id|advertisinginfo|id de publicidad'),
    ('Publicidad y sugerencias', 'Anuncios en la pantalla de bloqueo', r'lock.?screen|pantalla de bloqueo|spotlight'),
    ('Publicidad y sugerencias', 'Recomendaciones del menú Inicio', r'start.?menu|men[uú] inicio|start.?recommend'),
    ('Publicidad y sugerencias', 'Contenido sugerido en Configuración', r'settings.?(ads|suggested)|suggested.?content|contenido sugerido'),
    ('Publicidad y sugerencias', 'Anuncios en el Explorador (OneDrive)', r'sync.?provider|file.?explorer.?ads|onedrivefileexplorerad|proveedores de sincronizaci'),
    ('Publicidad y sugerencias', '"Terminar de configurar el dispositivo"', r'finish.?setup|finish.?setting|terminar de configurar|whatsnew|welcome'),
    ('Publicidad y sugerencias', 'Consejos y sugerencias de Windows', r'\btips?\b|consejos|suggestion|sugerencia'),
    ('Publicidad y sugerencias', 'Instalación silenciosa de apps sugeridas', r'silent.?install|silentinstalled|consumer.?features|preinstalled|instalaci[oó]n silenciosa'),
    ('Publicidad y sugerencias', 'Pantalla de privacidad al iniciar sesión', r'privacy.?experience|oobe'),
    ('Búsqueda', 'Bing y búsqueda web en Inicio', r'bing|web.?search|b[uú]squeda web|search.?highlights|destacados de b'),
    ('Búsqueda', 'Cortana', r'cortana'),
    ('Búsqueda', 'Historial y permisos de la búsqueda', r'search|b[uú]squeda'),
    ('Sincronización y nube', 'Sincronización de configuración', r'\bsync|sincroniz'),
    ('Sincronización y nube', 'Portapapeles: historial y sincronización en la nube', r'clipboard|portapapeles|cbdhsvc'),
    ('Sincronización y nube', 'OneDrive', r'onedrive'),
    ('Sincronización y nube', 'Widgets y noticias', r'widget|news|noticias|webexperience|taskbarda'),
]


def _clave(a):
    if a['t'] == 'reg':
        return ('reg', a['ruta'].lower().replace('\\wow6432node', ''), (a['nombre'] or '').lower())
    if a['t'] in ('clave', 'tarea'):
        return (a['t'], a['ruta'].lower())
    if a['t'] == 'json':
        return ('json', a['archivo'].lower(), a['clave'].lower())
    return (a['t'], a['nombre'].lower())


def _titulo_desc(o):
    t = re.split(r'(?<=[.:;])\s', o['desc'] or o['nombre'])[0].rstrip('.:;')
    return t[:90]


def agrupar(opciones):
    corto = {o['id']: (o['id'] + ' ' + o['nombre']).lower() for o in opciones}
    texto = {o['id']: (o['id'] + ' ' + o['nombre'] + ' ' + (o['desc'] or '')).lower() for o in opciones}
    asign = {}          # id -> (sección, título)
    for o in opciones:
        i, tx = o['id'], texto[o['id']]
        if i in PAQUETES or len(o['acciones']) >= 40:
            asign[i] = ('Paquetes completos de un proyecto', _titulo_desc(o) + ' [' + o['proyecto'] + ']')
            continue
        if any(a['t'] in ('appx', 'capacidad') for a in o['acciones']):
            riesgo = any(str(a.get('nombre', '')).lower() in RIESGO_MEDIO for a in o['acciones'] if a['t'] in ('appx', 'capacidad'))
            asign[i] = ((SEC_QUITAR_RIESGO if riesgo else SEC_QUITAR), _titulo_desc(o))
            continue
        m = re.search(r'app.?access.?to|acceso (de las apps )?a|permission|consentstore|letapps', tx)
        if m or o['proyecto'] in ('ThisIsWin11',) and re.search(r'camera|microphone|contacts|calendar|account|call|email|messag|radio|notification|document|picture|video|file', i):
            for fuente in (corto[i], tx):
                for rx, nombre in RECURSOS:
                    if re.search(rx, fuente):
                        asign[i] = ('Permisos de las apps', ('Acceso de las apps a ' + nombre).replace(' a el ', ' al '))
                        break
                if i in asign:
                    break
            if i in asign:
                continue
        for fuente in (corto[i], tx):
            for sec, tit, rx in TEMAS:
                if re.search(rx, fuente):
                    asign[i] = (sec, tit)
                    break
            if i in asign:
                break

    # El resto: agrupar si tocan casi las mismas claves.
    resto = [o for o in opciones if o['id'] not in asign]
    S = {o['id']: frozenset(_clave(a) for a in o['acciones']) for o in resto}
    par = {i: i for i in S}

    def raiz(i):
        while par[i] != i:
            par[i] = par[par[i]]; i = par[i]
        return i
    ids = list(S)
    for x in range(len(ids)):
        for y in range(x + 1, len(ids)):
            a, b = S[ids[x]], S[ids[y]]
            inter = len(a & b)
            if inter and inter / len(a | b) >= 0.5:
                par[raiz(ids[x])] = raiz(ids[y])
    por_raiz = collections.defaultdict(list)
    for o in resto:
        por_raiz[raiz(o['id'])].append(o)
    for miembros in por_raiz.values():
        rep = max(miembros, key=lambda o: (len(o['acciones']), len(o['desc'] or '')))
        for o in miembros:
            asign[o['id']] = ('Otros ajustes de privacidad', _titulo_desc(rep))

    # Armar los grupos
    grupos = collections.OrderedDict()
    orden_sec = ['Inteligencia artificial', 'Ubicación y dispositivo', 'Permisos de las apps', 'Telemetría',
                 'Publicidad y sugerencias', 'Búsqueda', 'Navegadores', 'Programas', 'Sincronización y nube',
                 'Otros ajustes de privacidad', 'Paquetes completos de un proyecto',
                 SEC_QUITAR, SEC_QUITAR_RIESGO]
    por_id = {o['id']: o for o in opciones}
    for o in opciones:
        sec, tit = asign[o['id']]
        grupos.setdefault((sec, tit), []).append(o['id'])

    # Valor de la mayoría dentro de cada grupo
    for ids_g in grupos.values():
        votos = collections.defaultdict(collections.Counter)
        for i in ids_g:
            for a in por_id[i]['acciones']:
                if a['t'] == 'reg':
                    votos[_clave(a)][repr(a['on'])] += 1
        for i in ids_g:
            for a in por_id[i]['acciones']:
                if a['t'] == 'reg':
                    c = votos[_clave(a)]
                    if len(c) > 1:
                        ganador = c.most_common(1)[0][0]
                        if repr(a['on']) != ganador:
                            for b in (x for j in ids_g for x in por_id[j]['acciones']):
                                if b['t'] == 'reg' and _clave(b) == _clave(a) and repr(b['on']) == ganador:
                                    a['tipo'], a['on'] = b['tipo'], b['on']
                                    break

    salida = []
    for (sec, tit), ids_g in sorted(grupos.items(), key=lambda kv: (orden_sec.index(kv[0][0]), kv[0][1].lower())):
        proyectos = sorted({por_id[i]['proyecto'] for i in ids_g})
        salida.append({'id': 'g%03d' % len(salida), 'seccion': sec, 'titulo': tit,
                       'proyectos': proyectos, 'opciones': ids_g})
    return salida
