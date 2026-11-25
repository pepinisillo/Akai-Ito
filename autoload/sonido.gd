extends Node
## Reproduce efectos de sonido. Mantiene un grupo de reproductores reutilizables
## para no crear nodos en cada disparo.
##   reproducir(nombre): sonido sin posición (los del jugador).
##   reproducir_en(nombre, posicion): sonido en el mundo 3D (enemigos, compañero).
##
## Los archivos están en res://sonidos/<nombre>.wav.

const CARPETA := "res://sonidos/"
const REPRODUCTORES_2D := 8
const REPRODUCTORES_3D := 16
## Variación de tono al azar para que un mismo sonido repetido no canse.
const VARIACION_TONO := 0.08

var _sonidos: Dictionary = {}
var _voz: AudioStreamPlayer
var _planos: Array[AudioStreamPlayer] = []
var _espaciales: Array[AudioStreamPlayer3D] = []
var _siguiente_plano := 0
var _siguiente_espacial := 0


func _ready() -> void:
	for i in REPRODUCTORES_2D:
		var reproductor := AudioStreamPlayer.new()
		add_child(reproductor)
		_planos.append(reproductor)
	for i in REPRODUCTORES_3D:
		var reproductor := AudioStreamPlayer3D.new()
		reproductor.unit_size = 8.0
		reproductor.max_distance = 60.0
		add_child(reproductor)
		_espaciales.append(reproductor)
	_voz = AudioStreamPlayer.new()
	add_child(_voz)
	Dialogos.voz.connect(reproducir_voz)
	Eventos.habilidad_usada.connect(func(_n: String) -> void: reproducir("habilidad"))
	Eventos.descontrol_iniciado.connect(reproducir.bind("habilidad", 3.0, 0.7))


func reproducir(nombre: String, volumen_db := 0.0, tono := 1.0) -> void:
	var sonido := _cargar(nombre)
	if sonido == null:
		return
	var reproductor := _planos[_siguiente_plano]
	_siguiente_plano = (_siguiente_plano + 1) % _planos.size()
	_preparar(reproductor, sonido, volumen_db, tono)
	reproductor.play()


func reproducir_en(nombre: String, posicion: Vector3, volumen_db := 0.0) -> void:
	var sonido := _cargar(nombre)
	if sonido == null:
		return
	var reproductor := _espaciales[_siguiente_espacial]
	_siguiente_espacial = (_siguiente_espacial + 1) % _espaciales.size()
	reproductor.global_position = posicion
	_preparar(reproductor, sonido, volumen_db, 1.0)
	reproductor.play()


## Voz de una línea de diálogo. Corta la anterior para que no se pisen.
func reproducir_voz(ruta: String) -> void:
	if not ResourceLoader.exists(ruta):
		return
	_voz.stream = load(ruta)
	_voz.play()


func detener_voz() -> void:
	_voz.stop()


func _preparar(reproductor: Node, sonido: AudioStream, volumen_db: float, tono: float) -> void:
	reproductor.stream = sonido
	reproductor.volume_db = volumen_db
	reproductor.pitch_scale = tono * randf_range(1.0 - VARIACION_TONO, 1.0 + VARIACION_TONO)


func _cargar(nombre: String) -> AudioStream:
	if not _sonidos.has(nombre):
		var ruta := CARPETA + nombre + ".wav"
		_sonidos[nombre] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _sonidos[nombre]
