class_name GestorOleadas
extends Node3D
## Controla las oleadas de una arena: cuenta atrás, aparición escalonada de
## enemigos en los puntos de aparición y fin de la arena.
##
## Los puntos de aparición son los hijos del nodo PuntosAparicion. Se prefieren
## los que están lejos del jugador, para que nadie aparezca a su lado.
## Si los datos tienen jefe, tras la última oleada aparece en el nodo PuntoJefe.
## Si además tienen asedio, al derrotar al jefe llegan enemigos sin parar hasta
## que se acaba el tiempo. La arena se supera al terminar todo.

enum Estado { ESPERA, EN_CURSO, ESPERA_DESBLOQUEO, ESPERA_JEFE, JEFE, ASEDIO, TERMINADA }

const DISTANCIA_MINIMA_APARICION := 10.0
## Desplazamiento al azar alrededor del punto, para que no aparezcan apilados.
const DISPERSION_APARICION := 1.0

@export var datos: DatosOleadas

@onready var _puntos: Array[Node] = $PuntosAparicion.get_children()

var oleada_actual := 0
var _estado := Estado.ESPERA
var _espera := 0.0
var _segundo_anunciado := -1
var _tiempo_oleada := 0.0
## Enemigos que faltan por aparecer: {escena, tiempo}, ordenados por tiempo.
var _pendientes: Array[Dictionary] = []
var _vivos: Array[Node] = []
var jefe: Node3D
var _jefe_desbloqueado := false
## Segundos hasta la siguiente aparición de cada grupo del asedio.
var _relojes_asedio: Array[float] = []


func _ready() -> void:
	Eventos.enemigo_muerto.connect(_al_morir_enemigo)
	_iniciar_espera(datos.espera_inicial)


func _physics_process(delta: float) -> void:
	match _estado:
		Estado.ESPERA:
			_espera -= delta
			var segundos := ceili(_espera)
			if segundos != _segundo_anunciado:
				_segundo_anunciado = segundos
				Eventos.cuenta_atras_oleada.emit(segundos, oleada_actual + 1, datos.oleadas.size())
			if _espera <= 0.0:
				_iniciar_oleada()
		Estado.ESPERA_JEFE:
			_espera -= delta
			var segundos_jefe := ceili(_espera)
			if segundos_jefe != _segundo_anunciado:
				_segundo_anunciado = segundos_jefe
				Eventos.cuenta_atras_jefe.emit(segundos_jefe)
			if _espera <= 0.0:
				_aparecer_jefe()
		Estado.ASEDIO:
			_espera -= delta
			var segundos_asedio := ceili(_espera)
			if segundos_asedio != _segundo_anunciado:
				_segundo_anunciado = segundos_asedio
				Eventos.temporizador_mision.emit(segundos_asedio)
			for i in _relojes_asedio.size():
				_relojes_asedio[i] -= delta
				if _relojes_asedio[i] <= 0.0:
					_relojes_asedio[i] = datos.grupos_asedio[i].intervalo
					_aparecer(datos.grupos_asedio[i].escena)
			if _espera <= 0.0:
				_superar_arena()
		Estado.EN_CURSO:
			_tiempo_oleada += delta
			while not _pendientes.is_empty() and _pendientes[0].tiempo <= _tiempo_oleada:
				_aparecer(_pendientes.pop_front().escena)
			if _pendientes.is_empty() and _vivos.is_empty():
				_terminar_oleada()


func enemigos_restantes() -> int:
	return _pendientes.size() + _vivos.size()


func _iniciar_espera(segundos: float) -> void:
	_estado = Estado.ESPERA
	_espera = segundos
	_segundo_anunciado = -1


func _iniciar_oleada() -> void:
	oleada_actual += 1
	_pendientes.clear()
	for grupo in datos.oleadas[oleada_actual - 1].grupos:
		for i in grupo.cantidad:
			_pendientes.append({"escena": grupo.escena, "tiempo": grupo.retraso + i * grupo.intervalo})
	_pendientes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tiempo < b.tiempo)
	_tiempo_oleada = 0.0
	_estado = Estado.EN_CURSO
	Eventos.oleada_iniciada.emit(oleada_actual, datos.oleadas.size())
	Eventos.enemigos_restantes.emit(enemigos_restantes())


func _aparecer(escena: PackedScene) -> void:
	var enemigo: Node3D = escena.instantiate()
	add_child(enemigo)
	enemigo.global_position = _elegir_punto()
	_vivos.append(enemigo)


func _elegir_punto() -> Vector3:
	var jugador := get_tree().get_first_node_in_group("jugador") as Node3D
	var candidatos := _puntos
	if jugador:
		var lejanos := _puntos.filter(func(p: Node3D) -> bool:
			return p.global_position.distance_to(jugador.global_position) >= DISTANCIA_MINIMA_APARICION)
		if not lejanos.is_empty():
			candidatos = lejanos
	var punto: Node3D = candidatos.pick_random()
	var desvio := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * DISPERSION_APARICION
	return punto.global_position + desvio


func _al_morir_enemigo(enemigo: Node3D, _datos: DatosEnemigo) -> void:
	if _vivos.has(enemigo):
		_vivos.erase(enemigo)
		Eventos.enemigos_restantes.emit(enemigos_restantes())


func _terminar_oleada() -> void:
	var total := datos.oleadas.size()
	Eventos.oleada_terminada.emit(oleada_actual, total)
	if oleada_actual >= total:
		if datos.escena_jefe and datos.jefe_requiere_desbloqueo and not _jefe_desbloqueado:
			_estado = Estado.ESPERA_DESBLOQUEO
			Eventos.jefe_bloqueado.emit()
		elif datos.escena_jefe:
			_esperar_jefe()
		else:
			_superar_arena()
	else:
		_iniciar_espera(datos.descanso)


## Permite que aparezca el jefe. Si las oleadas ya terminaron, empieza su cuenta atrás.
func desbloquear_jefe() -> void:
	_jefe_desbloqueado = true
	if _estado == Estado.ESPERA_DESBLOQUEO:
		_esperar_jefe()


func _esperar_jefe() -> void:
	_estado = Estado.ESPERA_JEFE
	_espera = datos.espera_jefe
	_segundo_anunciado = -1


func _aparecer_jefe() -> void:
	_estado = Estado.JEFE
	jefe = datos.escena_jefe.instantiate()
	add_child(jefe)
	var punto := get_node_or_null("PuntoJefe") as Node3D
	jefe.global_position = punto.global_position if punto else _elegir_punto()
	jefe.murio.connect(func(_j: Node) -> void: _tras_el_jefe())
	Eventos.jefe_aparecido.emit(jefe)


func _tras_el_jefe() -> void:
	if datos.duracion_asedio <= 0.0:
		_superar_arena()
		return
	_estado = Estado.ASEDIO
	_espera = datos.duracion_asedio
	_segundo_anunciado = -1
	_relojes_asedio.clear()
	for grupo in datos.grupos_asedio:
		_relojes_asedio.append(grupo.retraso)
	Eventos.asedio_iniciado.emit(datos.duracion_asedio)


func _superar_arena() -> void:
	_estado = Estado.TERMINADA
	Eventos.arena_superada.emit()
