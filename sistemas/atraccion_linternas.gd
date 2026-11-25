class_name AtraccionLinternas
extends Node3D
## Une las linternas de la arena con las oleadas:
##   - Cada cierto tiempo, las linternas encendidas llaman enemigos que aparecen
##     a su alrededor: más linternas encendidas, más enemigos.
##   - Al apagarse todas, desbloquea al jefe del GestorOleadas.
## La atracción empieza con la primera oleada.

@export var datos: DatosLinternas
@export var gestor: GestorOleadas
@export var escena_atraida: PackedScene

var _linternas: Array[Linterna] = []
var _activa := false
var _reloj := 0.0
var _atraidos: Array[Node] = []


func _ready() -> void:
	for nodo in get_tree().get_nodes_in_group("linternas"):
		var linterna := nodo as Linterna
		linterna.configurar(datos.vida_linterna)
		_linternas.append(linterna)
	Eventos.linterna_apagada.connect(_al_apagarse)
	Eventos.oleada_iniciada.connect(func(_n: int, _t: int) -> void: _activa = true)
	_anunciar.call_deferred()


func _physics_process(delta: float) -> void:
	if not _activa or encendidas() == 0:
		return
	_reloj += delta
	if _reloj < datos.intervalo:
		return
	_reloj = 0.0
	_atraidos = _atraidos.filter(func(e: Node) -> bool: return is_instance_valid(e) and not e.muerto)
	var cantidad := ceili(float(encendidas()) / datos.linternas_por_enemigo)
	for i in mini(cantidad, datos.maximo_atraidos - _atraidos.size()):
		_atraer()


func encendidas() -> int:
	return _linternas.filter(func(l: Linterna) -> bool: return l.encendida).size()


func _atraer() -> void:
	var lista := _linternas.filter(func(l: Linterna) -> bool: return l.encendida)
	var linterna: Linterna = lista.pick_random()
	var jugador := get_tree().get_first_node_in_group("jugador") as Node3D
	var mapa := get_world_3d().navigation_map
	for intento in 6:
		var angulo := randf() * TAU
		var distancia := randf_range(datos.distancia_minima, datos.distancia_maxima)
		var punto := linterna.global_position + Vector3(cos(angulo), 0.0, sin(angulo)) * distancia
		# Se ajusta al suelo caminable más cercano.
		punto = NavigationServer3D.map_get_closest_point(mapa, punto)
		if jugador and punto.distance_to(jugador.global_position) < datos.distancia_al_jugador:
			continue
		var enemigo: Node3D = escena_atraida.instantiate()
		add_child(enemigo)
		enemigo.global_position = punto + Vector3(0.0, 0.05, 0.0)
		_atraidos.append(enemigo)
		return


func _al_apagarse(_linterna: Node3D) -> void:
	_anunciar()
	if encendidas() == 0:
		Eventos.linternas_apagadas.emit()
		if gestor:
			gestor.desbloquear_jefe()


func _anunciar() -> void:
	var quedan := encendidas()
	if quedan > 0:
		Eventos.objetivo_texto.emit("Linternas encendidas: %d / %d" % [quedan, _linternas.size()])
	else:
		Eventos.objetivo_texto.emit("Linternas apagadas")
