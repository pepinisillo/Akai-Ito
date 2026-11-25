class_name VampiroSoldado
extends CharacterBody3D
## Vampiro soldado: persigue al jugador por la malla de navegación y lo ataca
## cuerpo a cuerpo con un aviso previo.
##
## Máquina de estados pequeña:
##   PERSEGUIR → (en alcance) PREPARAR → GOLPEAR → ENFRIAR → PERSEGUIR
##   cualquier estado → (vida en 0) MUERTO

enum Estado { PERSEGUIR, PREPARAR, ENFRIAR, MUERTO }

## Cada cuánto se recalcula la ruta. Recalcularla en cada cuadro es innecesario.
const INTERVALO_RUTA := 0.2
const DURACION_DESTELLO_GOLPE := 0.08

signal murio(enemigo: Node3D)

@export var datos: DatosEnemigo

@onready var _salud: Salud = $Salud
@onready var _navegador: NavigationAgent3D = $Navegador
@onready var _modelo: Node3D = $Modelo
@onready var _barra_vida: GeometryInstance3D = $BarraVida
@onready var _zona_cuerpo: ZonaGolpe = $ZonaCuerpo
@onready var _zona_cabeza: ZonaGolpe = $ZonaCabeza
@onready var _material_golpe: Material = preload("res://entidades/enemigos/material_golpe.tres")

var _gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _estado := Estado.PERSEGUIR
var _temporizador := 0.0
var _temporizador_ruta := 0.0
var _destello_restante := 0.0
var _objetivo: Node3D


func _ready() -> void:
	_salud.configurar(datos.vida)
	_zona_cabeza.multiplicador = datos.multiplicador_punto_debil
	_salud.cambio.connect(_al_cambiar_vida)
	_salud.dano_recibido.connect(_al_recibir_dano)
	_salud.murio.connect(_al_morir)
	_barra_vida.visible = false


func _physics_process(delta: float) -> void:
	_actualizar_destello(delta)
	if _estado == Estado.MUERTO:
		return

	if not is_on_floor():
		velocity.y -= _gravedad * delta

	_objetivo = _buscar_objetivo()
	var velocidad_deseada := Vector3.ZERO

	match _estado:
		Estado.PERSEGUIR:
			if _objetivo:
				if _distancia_al_objetivo() <= datos.alcance_ataque:
					_cambiar_estado(Estado.PREPARAR, datos.preparacion_ataque)
				else:
					velocidad_deseada = _direccion_de_ruta(delta) * datos.velocidad
		Estado.PREPARAR:
			_temporizador -= delta
			if _temporizador <= 0.0:
				_golpear()
				_cambiar_estado(Estado.ENFRIAR, datos.enfriamiento_ataque)
		Estado.ENFRIAR:
			_temporizador -= delta
			if _temporizador <= 0.0:
				_cambiar_estado(Estado.PERSEGUIR)

	if _objetivo:
		_girar_hacia(_objetivo.global_position, delta)

	var horizontal := Vector2(velocity.x, velocity.z).move_toward(
		Vector2(velocidad_deseada.x, velocidad_deseada.z), datos.aceleracion * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	move_and_slide()
	_animar_modelo(delta)


func _buscar_objetivo() -> Node3D:
	return get_tree().get_first_node_in_group("jugador") as Node3D


func _distancia_al_objetivo() -> float:
	var diferencia := _objetivo.global_position - global_position
	diferencia.y = 0.0
	return diferencia.length()


func _direccion_de_ruta(delta: float) -> Vector3:
	_temporizador_ruta -= delta
	if _temporizador_ruta <= 0.0:
		_temporizador_ruta = INTERVALO_RUTA
		_navegador.target_position = _objetivo.global_position
	var siguiente := _navegador.get_next_path_position()
	var direccion := siguiente - global_position
	direccion.y = 0.0
	return direccion.normalized()


func _girar_hacia(punto: Vector3, delta: float) -> void:
	var direccion := punto - global_position
	direccion.y = 0.0
	if direccion.length_squared() < 0.001:
		return
	# Con rotación 0, el modelo mira hacia -Z; atan2 da el ángulo para mirar a «direccion».
	var angulo := atan2(-direccion.x, -direccion.z)
	rotation.y = rotate_toward(rotation.y, angulo, deg_to_rad(datos.velocidad_giro) * delta)


func _golpear() -> void:
	# Solo acierta si el objetivo sigue cerca: alejarse durante el aviso esquiva el golpe.
	if _objetivo and _distancia_al_objetivo() <= datos.alcance_ataque * 1.15:
		if _objetivo.has_method("recibir_dano"):
			_objetivo.recibir_dano(datos.dano)


func _cambiar_estado(nuevo: Estado, duracion := 0.0) -> void:
	_estado = nuevo
	_temporizador = duracion


## Durante la preparación el cuerpo se echa hacia atrás: es el aviso del golpe.
func _animar_modelo(delta: float) -> void:
	var inclinacion := deg_to_rad(-20.0) if _estado == Estado.PREPARAR else 0.0
	_modelo.rotation.x = lerpf(_modelo.rotation.x, inclinacion, 1.0 - exp(-12.0 * delta))


func _al_cambiar_vida(actual: float, maxima: float) -> void:
	_barra_vida.visible = actual < maxima and actual > 0.0
	_barra_vida.set_instance_shader_parameter("progreso", actual / maxima)


func _al_recibir_dano(_cantidad: float, _es_critico: bool) -> void:
	_destello_restante = DURACION_DESTELLO_GOLPE


func _actualizar_destello(delta: float) -> void:
	if _destello_restante <= 0.0:
		return
	_destello_restante -= delta
	var material := _material_golpe if _destello_restante > 0.0 else null
	for malla in _modelo.get_children():
		if malla is GeometryInstance3D:
			malla.material_overlay = material


func _al_morir() -> void:
	_estado = Estado.MUERTO
	_zona_cuerpo.desactivar()
	_zona_cabeza.desactivar()
	set_deferred("collision_layer", 0)
	murio.emit(self)
	Eventos.enemigo_muerto.emit(self, datos)

	var animacion := create_tween()
	animacion.tween_property(_modelo, "rotation:x", deg_to_rad(80.0), 0.35)
	animacion.tween_interval(0.8)
	animacion.tween_property(_modelo, "scale", Vector3.ONE * 0.01, 0.3)
	animacion.tween_callback(queue_free)
