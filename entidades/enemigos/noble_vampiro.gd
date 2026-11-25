class_name NobleVampiro
extends Enemigo
## Jefe: noble vampiro con tres fases. Cada ataque se anuncia con un destello
## rojo antes de golpear.
##
##   ACERCARSE → (elige ataque) AVISO → TAJO / ráfaga / invocación → DESCANSO → ACERCARSE
##
## Fase 2 (vida ≤ 66 %): puede invocar vampiros soldados.
## Fase 3 (vida ≤ 33 %): se mueve y avisa más rápido.

enum Estado { ACERCARSE, AVISO, TAJO, DESCANSO }
enum Ataque { TAJO, RAFAGA, INVOCAR }

const ACERCARSE_MAXIMO := 3.0
const ALTURA_DISPARO := 1.5
const RADIO_INVOCACION := 2.5
const PARPADEO := 0.16

@export var escena_proyectil: PackedScene
@export var escena_esbirro: PackedScene

@onready var _material_aviso: Material = preload("res://entidades/enemigos/material_aviso.tres")

var fase := 1
var _d: DatosJefe
var _estado := Estado.DESCANSO
var _restante := 1.5
var _ataque := Ataque.TAJO
var _direccion_tajo := Vector3.ZERO
var _golpeo := false
var _esbirros: Array[Node] = []


func _ready() -> void:
	super._ready()
	_d = datos as DatosJefe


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
			if distancia > _d.distancia_preferida:
				deseada = _direccion_de_ruta(_objetivo.global_position, delta) * datos.velocidad * _factor_fase()
			if distancia <= _d.distancia_preferida or _restante <= 0.0:
				_elegir_ataque()
		Estado.AVISO:
			_girar_hacia(_objetivo.global_position, delta)
			if _restante <= 0.0:
				_ejecutar_ataque()
		Estado.TAJO:
			deseada = _direccion_tajo * _d.velocidad_tajo
			if not _golpeo and _distancia_al_objetivo() < _d.radio_tajo:
				_golpeo = true
				if _objetivo.has_method("recibir_dano"):
					_objetivo.recibir_dano(_d.dano_tajo)
			if _restante <= 0.0 or (is_on_wall() and _restante < _d.duracion_tajo - 0.1):
				_descansar()
		Estado.DESCANSO:
			_girar_hacia(_objetivo.global_position, delta)
			if _restante <= 0.0:
				_cambiar_estado(Estado.ACERCARSE, ACERCARSE_MAXIMO)
	return deseada


func _aceleracion_actual() -> float:
	return 80.0 if _estado == Estado.TAJO else datos.aceleracion


func _elegir_ataque() -> void:
	var opciones: Array[Ataque] = [Ataque.TAJO, Ataque.RAFAGA]
	if fase >= 2 and _esbirros_vivos() < _d.esbirros_maximos:
		opciones.append(Ataque.INVOCAR)
	_ataque = opciones.pick_random()
	_cambiar_estado(Estado.AVISO, _d.aviso_ataque / _factor_fase())


func _ejecutar_ataque() -> void:
	match _ataque:
		Ataque.TAJO:
			_direccion_tajo = _objetivo.global_position - global_position
			_direccion_tajo.y = 0.0
			_direccion_tajo = _direccion_tajo.normalized()
			_golpeo = false
			_cambiar_estado(Estado.TAJO, _d.duracion_tajo)
		Ataque.RAFAGA:
			_disparar_rafaga()
			_descansar()
		Ataque.INVOCAR:
			_invocar()
			_descansar()


## Abanico de proyectiles centrado en el objetivo; más proyectiles en cada fase.
func _disparar_rafaga() -> void:
	var cantidad: int = _d.proyectiles_por_fase[mini(fase, _d.proyectiles_por_fase.size()) - 1]
	var origen := global_position + Vector3(0.0, ALTURA_DISPARO, 0.0)
	var base := (_pecho_objetivo() - origen).normalized()
	for i in cantidad:
		var fraccion := 0.5 if cantidad == 1 else float(i) / (cantidad - 1)
		var angulo := deg_to_rad(lerpf(-_d.apertura_rafaga / 2.0, _d.apertura_rafaga / 2.0, fraccion))
		var proyectil: ProyectilSangre = escena_proyectil.instantiate()
		get_tree().current_scene.add_child(proyectil)
		proyectil.disparar(origen, base.rotated(Vector3.UP, angulo), _d.velocidad_proyectil, _d.dano_proyectil, [get_rid()])
	Sonido.reproducir_en("disparo_enemigo", origen, 3.0)


func _invocar() -> void:
	for i in _d.esbirros_por_invocacion:
		var esbirro: Node3D = escena_esbirro.instantiate()
		get_parent().add_child(esbirro)
		var angulo := TAU * i / _d.esbirros_por_invocacion + randf() * 0.5
		esbirro.global_position = global_position + Vector3(cos(angulo), 0.0, sin(angulo)) * RADIO_INVOCACION
		_esbirros.append(esbirro)


func _esbirros_vivos() -> int:
	_esbirros = _esbirros.filter(func(e: Node) -> bool: return is_instance_valid(e) and not e.muerto)
	return _esbirros.size()


func _descansar() -> void:
	_cambiar_estado(Estado.DESCANSO, _d.descanso_por_fase[mini(fase, _d.descanso_por_fase.size()) - 1])


func _actualizar_fase() -> void:
	var proporcion := _salud.proporcion()
	var nueva := 3 if proporcion <= _d.umbral_fase_3 else (2 if proporcion <= _d.umbral_fase_2 else 1)
	if nueva != fase:
		fase = nueva
		Eventos.jefe_fase.emit(fase)


func _factor_fase() -> float:
	return _d.multiplicador_fase_3 if fase >= 3 else 1.0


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
	var escala := 1.08 if avisando else 1.0
	_modelo.scale = _modelo.scale.lerp(Vector3.ONE * escala, 1.0 - exp(-10.0 * delta))
	var inclinacion := deg_to_rad(15.0) if _estado == Estado.TAJO else 0.0
	_modelo.rotation.x = lerpf(_modelo.rotation.x, -inclinacion, 1.0 - exp(-12.0 * delta))


## Durante el aviso levanta la espada; en el tajo, la baja.
func _animaciones_modelo() -> Array[String]:
	match _estado:
		Estado.AVISO:
			return ["preparar", "reposo"]
		Estado.TAJO:
			return ["atacar", "reposo"]
	return super()


## La barra de vida del jefe va en el HUD, no sobre su cabeza.
func _al_cambiar_vida(_actual: float, _maxima: float) -> void:
	pass


func _antes_de_morir() -> void:
	for esbirro in _esbirros:
		if is_instance_valid(esbirro) and not esbirro.muerto:
			esbirro.get_node("Salud").recibir_dano(INF)
	Eventos.jefe_derrotado.emit()
