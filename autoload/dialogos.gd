extends Node
## Carga los diálogos de una misión desde JSON y los reparte:
##   - Líneas de evento: mensajes flotantes que salen una sola vez cuando ocurre
##     su evento (por ejemplo «oleada_iniciada:2»), encadenados si son varios.
##   - Reacciones: frases cortas por evento, al azar y sin repetirse hasta haber
##     usado todas, con una pausa mínima entre una y otra.
##   - Escenas: conversaciones que detienen el juego (inicio y final).
##
## Busca datos/dialogos/<misión>_<personaje>.json y, si no existe, usa el ejemplo.

signal mensaje(habla: String, texto: String)
## Ruta del audio de una línea flotante o de reacción, si tiene voz grabada.
signal voz(ruta: String)
signal escena_iniciada(lineas: Array, personajes: Dictionary)
signal escena_terminada(id: String)

const CARPETA := "res://datos/dialogos/"
const ARCHIVO_EJEMPLO := "ejemplo.json"
## Segundos mínimos entre dos reacciones, para no saturar la pantalla.
const PAUSA_ENTRE_REACCIONES := 4.0
## Segundos entre líneas encadenadas de un mismo evento.
const SEPARACION_LINEAS := 1.6

var personajes: Dictionary = {}
var archivo_cargado := ""

var _lineas: Array = []
var _reacciones: Dictionary = {}
var _bolsas: Dictionary = {}
var _ultima_de_evento: Dictionary = {}
var _usadas: Dictionary = {}
var _ultima_reaccion := -INF
var _escena_actual := ""


func _ready() -> void:
	Eventos.arma_recogida.connect(func(datos: DatosArma) -> void:
		if datos.rareza and datos.rareza.orden >= 3:
			disparar("arma_epica_recogida"))
	Eventos.jugador_derribado.connect(disparar.bind("jugador_derribado"))
	Eventos.jugador_levantado.connect(disparar.bind("jugador_levantado"))
	Eventos.companero_derribado.connect(disparar.bind("companero_derribado"))
	Eventos.companero_levantado.connect(disparar.bind("companero_levantado"))
	Eventos.habilidad_usada.connect(func(_nombre: String) -> void: disparar("habilidad_usada"))
	Eventos.descontrol_iniciado.connect(disparar.bind("descontrol_iniciado"))
	Eventos.oleada_iniciada.connect(func(n: int, _t: int) -> void: disparar("oleada_iniciada:%d" % n))
	Eventos.oleada_terminada.connect(func(n: int, _t: int) -> void: disparar("oleada_terminada:%d" % n))
	Eventos.jefe_aparecido.connect(func(_j: Node3D) -> void: disparar("jefe_aparecido"))
	Eventos.jefe_fase.connect(func(f: int) -> void: disparar("jefe_fase:%d" % f))
	Eventos.jefe_derrotado.connect(disparar.bind("jefe_derrotado"))
	Eventos.objetivo_en_peligro.connect(disparar.bind("objetivo_en_peligro"))
	Eventos.linterna_apagada.connect(func(_l: Node3D) -> void: disparar("linterna_apagada"))
	Eventos.linternas_apagadas.connect(disparar.bind("linternas_apagadas"))
	Eventos.jefe_bloqueado.connect(disparar.bind("jefe_bloqueado"))
	Eventos.asedio_iniciado.connect(func(_d: float) -> void: disparar("asedio_iniciado"))


func cargar(mision: String, jugador: String) -> bool:
	var ruta := CARPETA + "%s_%s.json" % [mision, jugador]
	if not FileAccess.file_exists(ruta):
		ruta = CARPETA + ARCHIVO_EJEMPLO
	var contenido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if not contenido is Dictionary:
		push_error("Diálogos no válidos en %s" % ruta)
		return false
	archivo_cargado = ruta
	personajes = contenido.get("personajes", {})
	_lineas = contenido.get("lineas", [])
	_reacciones = contenido.get("reacciones", {})
	_bolsas.clear()
	_ultima_de_evento.clear()
	_usadas.clear()
	_ultima_reaccion = -INF
	return true


func nombre_de(id: String) -> String:
	return personajes.get(id, {}).get("nombre", id.capitalize())


func color_de(id: String) -> Color:
	return Color.from_string(personajes.get(id, {}).get("color", "#ffffff"), Color.WHITE)


func iniciar_escena(id: String) -> bool:
	var lineas := _lineas.filter(func(l: Dictionary) -> bool:
		return l.get("tipo") == "escena" and l.get("escena") == id)
	if lineas.is_empty():
		return false
	_escena_actual = id
	escena_iniciada.emit(lineas, personajes)
	return true


func terminar_escena() -> void:
	var id := _escena_actual
	_escena_actual = ""
	escena_terminada.emit(id)


func en_escena() -> bool:
	return _escena_actual != ""


func disparar(evento: String) -> void:
	# 1. Líneas de este evento que aún no se mostraron, encadenadas.
	var pendientes := _lineas.filter(func(l: Dictionary) -> bool:
		return l.get("tipo") == "flotante" and l.get("evento") == evento and not _usadas.has(l.get("id")))
	if not pendientes.is_empty():
		for i in pendientes.size():
			_usadas[pendientes[i].get("id")] = true
			_emitir(pendientes[i], i * SEPARACION_LINEAS)
		_ultima_reaccion = _ahora()
		return

	# 2. Una reacción al azar, si pasó la pausa mínima.
	var opciones: Array = _reacciones.get(evento, [])
	if opciones.is_empty() or _ahora() - _ultima_reaccion < PAUSA_ENTRE_REACCIONES:
		return
	_ultima_reaccion = _ahora()
	var reaccion: Variant = opciones[_sacar_de_bolsa(evento, opciones.size())]
	# Una reacción puede ser una línea o una lista de líneas (pregunta y respuesta).
	var secuencia: Array = reaccion if reaccion is Array else [reaccion]
	for i in secuencia.size():
		_emitir(secuencia[i], i * SEPARACION_LINEAS)


## Bolsa barajada por evento: no se repite una reacción hasta usar todas, y la
## primera de una bolsa nueva nunca es la última de la anterior.
func _sacar_de_bolsa(evento: String, cantidad: int) -> int:
	var bolsa: Array = _bolsas.get(evento, [])
	if bolsa.is_empty():
		bolsa = range(cantidad)
		bolsa.shuffle()
		if cantidad > 1 and bolsa.back() == _ultima_de_evento.get(evento, -1):
			bolsa.reverse()
		_bolsas[evento] = bolsa
	var indice: int = bolsa.pop_back()
	_ultima_de_evento[evento] = indice
	return indice


func _emitir(linea: Dictionary, retraso: float) -> void:
	if retraso <= 0.0:
		_mostrar(linea)
	else:
		get_tree().create_timer(retraso).timeout.connect(_mostrar.bind(linea))


func _mostrar(linea: Dictionary) -> void:
	mensaje.emit(linea.get("habla", ""), linea.get("texto", ""))
	var audio: Variant = linea.get("audio")
	if audio is String and audio != "":
		voz.emit(audio)


func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0
