class_name JineteColosal
extends Enemigo
## Jefe de la misión 2: un Jinete enorme y sin diálogo. Cada ataque tiene aviso:
##   - Pisotón: un anillo rojo crece en el suelo; al llenarse, daña a quien esté
##     dentro y en el suelo (saltar lo esquiva).
##   - Embestida: destella, carga en línea recta; si choca con una pared queda
##     aturdido.
##   - Crías (desde la fase 2): suelta Jinetes pequeños.
## Fase 3: avisa y descansa menos.

enum Estado { ACERCARSE, AVISO, EMBESTIDA, ATURDIDO, DESCANSO }
enum Ataque { PISOTON, EMBESTIDA, CRIAS }

const ACERCARSE_MAXIMO := 4.0
const PARPADEO := 0.16
const RADIO_CRIAS := 4.0

@export var escena_cria: PackedScene

@onready var _anillo: MeshInstance3D = $Anillo
@onready var _material_aviso: Material = preload("res://entidades/enemigos/material_aviso.tres")

var fase := 1
var _d: DatosJefeColosal
var _estado := Estado.DESCANSO
var _restante := 2.0
var _duracion_aviso := 1.0
var _ataque := Ataque.PISOTON
var _direccion := Vector3.ZERO
var _golpeados: Array[Node] = []
var _crias: Array[Node] = []


func _ready() -> void:
	super._ready()
	_d = datos as DatosJefeColosal
	_anillo.visible = false


func _decidir(delta: float) -> Vector3:
	if not _objetivo:
		return Vector3.ZERO
	_actualizar_fase()
	_restante -= delta
	var deseada := Vector3.ZERO

	match _estado:
		Estado.ACERCARSE:
			_girar_hacia(_objetivo.global_position, delta)
			var distancia := _distancia_al_objetivo()
			if distancia > _d.distancia_ataque:
				deseada = _direccion_de_ruta(_objetivo.global_position, delta) * datos.velocidad
			if distancia <= _d.distancia_ataque or _restante <= 0.0:
				_elegir_ataque(distancia)
		Estado.AVISO:
			if _ataque != Ataque.PISOTON:
				_girar_hacia(_objetivo.global_position, delta)
			if _ataque == Ataque.PISOTON:
				var progreso := 1.0 - clampf(_restante / _duracion_aviso, 0.0, 1.0)
				_anillo.global_position = global_position + Vector3(0.0, 0.06, 0.0)
				_anillo.scale = Vector3(_d.radio_pisoton * progreso, 1.0, _d.radio_pisoton * progreso)
			if _restante <= 0.0:
				_ejecutar_ataque()
		Estado.EMBESTIDA:
			deseada = _direccion * _d.velocidad_embestida
			_golpear_en_radio(_d.radio_golpe_embestida, _d.dano_embestida, false)
			if is_on_wall() and _restante < _d.duracion_embestida - 0.2:
				_cambiar_estado(Estado.ATURDIDO, _d.aturdimiento)
			elif _restante <= 0.0:
				_descansar()
		Estado.ATURDIDO:
			if _restante <= 0.0:
				_descansar()
		Estado.DESCANSO:
			_girar_hacia(_objetivo.global_position, delta)
			if _restante <= 0.0:
				_cambiar_estado(Estado.ACERCARSE, ACERCARSE_MAXIMO)
	return deseada


func _aceleracion_actual() -> float:
	return 60.0 if _estado == Estado.EMBESTIDA else datos.aceleracion


func _elegir_ataque(distancia: float) -> void:
	var opciones: Array[Ataque] = []
	if distancia <= _d.radio_pisoton * 0.9:
		opciones.append(Ataque.PISOTON)
	if distancia > 5.0:
		opciones.append(Ataque.EMBESTIDA)
	if fase >= 2 and _crias_vivas() < _d.crias_maximas:
		opciones.append(Ataque.CRIAS)
	if opciones.is_empty():
		opciones.append(Ataque.PISOTON)
	_ataque = opciones.pick_random()
	var aviso := _d.aviso_pisoton if _ataque == Ataque.PISOTON else _d.aviso_embestida
	_duracion_aviso = aviso * (0.75 if fase >= 3 else 1.0)
	_cambiar_estado(Estado.AVISO, _duracion_aviso)
	_anillo.visible = _ataque == Ataque.PISOTON


func _ejecutar_ataque() -> void:
	_anillo.visible = false
	match _ataque:
		Ataque.PISOTON:
			_golpear_en_radio(_d.radio_pisoton, _d.dano_pisoton, true)
			Sonido.reproducir_en("muerte", global_position, 6.0)
			_descansar()
		Ataque.EMBESTIDA:
			_direccion = _objetivo.global_position - global_position
			_direccion.y = 0.0
			_direccion = _direccion.normalized()
			_golpeados.clear()
			_cambiar_estado(Estado.EMBESTIDA, _d.duracion_embestida)
		Ataque.CRIAS:
			for i in _d.crias_por_invocacion:
				var cria: Node3D = escena_cria.instantiate()
				get_parent().add_child(cria)
				var angulo := TAU * i / _d.crias_por_invocacion
				var punto := global_position + Vector3(cos(angulo), 0.0, sin(angulo)) * RADIO_CRIAS
				cria.global_position = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, punto)
				_crias.append(cria)
			_descansar()


## Daña una vez a cada aliado dentro del radio. Con «solo_en_suelo», quien está
## saltando se salva.
func _golpear_en_radio(radio: float, dano: float, solo_en_suelo: bool) -> void:
	if solo_en_suelo:
		_golpeados.clear()
	for aliado: Node3D in get_tree().get_nodes_in_group("aliados"):
		if _golpeados.has(aliado) or not _objetivo_valido(aliado) or _distancia_a(aliado.global_position) > radio:
			continue
		if solo_en_suelo and aliado is CharacterBody3D and not (aliado as CharacterBody3D).is_on_floor():
			continue
		_golpeados.append(aliado)
		if aliado.has_method("recibir_dano"):
			aliado.recibir_dano(dano)


func _crias_vivas() -> int:
	_crias = _crias.filter(func(c: Node) -> bool: return is_instance_valid(c) and not c.muerto)
	return _crias.size()


func _descansar() -> void:
	_cambiar_estado(Estado.DESCANSO, _d.descanso_por_fase[mini(fase, _d.descanso_por_fase.size()) - 1])


func _actualizar_fase() -> void:
	var proporcion := _salud.proporcion()
	var nueva := 3 if proporcion <= _d.umbral_fase_3 else (2 if proporcion <= _d.umbral_fase_2 else 1)
	if nueva != fase:
		fase = nueva
		Eventos.jefe_fase.emit(fase)


func _cambiar_estado(nuevo: Estado, duracion: float) -> void:
	_estado = nuevo
	_restante = duracion


func _animar(delta: float) -> void:
	var avisando := _estado == Estado.AVISO
	if avisando:
		var encendido := fmod(_restante, PARPADEO) < PARPADEO / 2.0
		for malla in _mallas:
			malla.material_overlay = _material_aviso if encendido else null
	elif _destello_restante <= 0.0:
		for malla in _mallas:
			malla.material_overlay = null
	var inclinacion := 0.0
	if _estado == Estado.AVISO and _ataque == Ataque.PISOTON:
		inclinacion = deg_to_rad(-12.0)
	elif _estado == Estado.ATURDIDO:
		inclinacion = deg_to_rad(10.0)
	_modelo.rotation.x = lerpf(_modelo.rotation.x, inclinacion, 1.0 - exp(-8.0 * delta))


## La barra de vida del jefe va en el HUD.
func _al_cambiar_vida(_actual: float, _maxima: float) -> void:
	pass


func _antes_de_morir() -> void:
	_anillo.visible = false
	for cria in _crias:
		if is_instance_valid(cria) and not cria.muerto:
			cria.get_node("Salud").recibir_dano(INF)
	Eventos.jefe_derrotado.emit()
