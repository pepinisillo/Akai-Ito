class_name Arma
extends Node3D
## Arma de fuego controlada desde fuera: el jugador (o la IA del compañero)
## llama a apretar_gatillo() y recargar(). El arma no lee el teclado.
##
## Cada bala es una consulta de rayo al espacio de física (intersect_ray) desde
## el centro de la cámara. Las consultas directas permiten lanzar varios rayos
## en el mismo cuadro, necesario para los perdigones de una escopeta.

signal disparo_realizado(datos: DatosArma)
signal municion_cambiada(en_cargador: int, en_reserva: int)
signal recarga_iniciada(duracion: float)
signal recarga_terminada

## Capa 1 (mundo) y capa 5 (golpes). Las balas ignoran los cuerpos de movimiento.
const MASCARA_BALAS := 0b10001
const DURACION_DESTELLO := 0.05

@export var datos: DatosArma
@export var escena_impacto: PackedScene

## Cuerpos que las balas atraviesan, como el propio tirador.
var excluir: Array[RID] = []
var en_cargador: int
var en_reserva: int

@onready var _modelo: Node3D = $Modelo
@onready var _destello: Node3D = $Modelo/Boca/Destello

var _espera := 0.0
var _recargando := false
var _recarga_restante := 0.0
var _destello_restante := 0.0
var _posicion_reposo: Vector3


func _ready() -> void:
	en_cargador = datos.cargador
	en_reserva = datos.reserva_maxima
	_posicion_reposo = _modelo.position
	_destello.visible = false


func _physics_process(delta: float) -> void:
	_espera = maxf(_espera - delta, 0.0)

	if _recargando:
		_recarga_restante -= delta
		if _recarga_restante <= 0.0:
			_terminar_recarga()

	_destello_restante -= delta
	_destello.visible = _destello_restante > 0.0
	_animar_modelo(delta)


## Se llama en cada cuadro en que el gatillo está presionado.
func apretar_gatillo(recien_presionado: bool) -> void:
	if not datos.automatica and not recien_presionado:
		return
	if _recargando or _espera > 0.0:
		return
	if en_cargador > 0:
		_disparar()
	else:
		recargar()


func recargar() -> void:
	if _recargando or en_cargador >= datos.cargador or en_reserva <= 0:
		return
	_recargando = true
	_recarga_restante = datos.tiempo_recarga
	recarga_iniciada.emit(datos.tiempo_recarga)


func esta_recargando() -> bool:
	return _recargando


func _disparar() -> void:
	en_cargador -= 1
	_espera = 1.0 / datos.disparos_por_segundo

	var camara := get_viewport().get_camera_3d()
	var origen := camara.global_position
	var espacio := get_world_3d().direct_space_state
	for i in datos.perdigones:
		var direccion := _direccion_con_dispersion(camara.global_basis)
		var consulta := PhysicsRayQueryParameters3D.create(
			origen, origen + direccion * datos.alcance, MASCARA_BALAS, excluir)
		consulta.collide_with_areas = true
		var resultado := espacio.intersect_ray(consulta)
		if not resultado.is_empty():
			_procesar_impacto(resultado, direccion)

	_destello_restante = DURACION_DESTELLO
	_destello.rotation.z = randf() * TAU
	_modelo.position.z += 0.06
	_modelo.rotation.x += deg_to_rad(6.0)

	disparo_realizado.emit(datos)
	municion_cambiada.emit(en_cargador, en_reserva)
	if en_cargador == 0:
		recargar()


## Desvía la dirección de la cámara un ángulo al azar dentro del cono de dispersión.
func _direccion_con_dispersion(base: Basis) -> Vector3:
	var adelante := -base.z
	var radio := tan(deg_to_rad(datos.dispersion_grados)) * sqrt(randf())
	var giro := randf() * TAU
	return (adelante + base.x * cos(giro) * radio + base.y * sin(giro) * radio).normalized()


func _procesar_impacto(resultado: Dictionary, direccion: Vector3) -> void:
	var golpeado: Object = resultado.collider
	if golpeado.has_method("recibir_bala"):
		golpeado.recibir_bala(datos.dano, resultado.position, direccion)
		return
	if escena_impacto:
		var marca: Node3D = escena_impacto.instantiate()
		get_tree().current_scene.add_child(marca)
		marca.global_position = resultado.position + resultado.normal * 0.01


func _terminar_recarga() -> void:
	var tomadas := mini(datos.cargador - en_cargador, en_reserva)
	en_cargador += tomadas
	en_reserva -= tomadas
	_recargando = false
	recarga_terminada.emit()
	municion_cambiada.emit(en_cargador, en_reserva)


## El modelo vuelve a su sitio tras el culatazo y baja durante la recarga.
func _animar_modelo(delta: float) -> void:
	var suavizado := 1.0 - exp(-14.0 * delta)
	var inclinacion := deg_to_rad(-35.0) if _recargando else 0.0
	_modelo.position = _modelo.position.lerp(_posicion_reposo, suavizado)
	_modelo.rotation.x = lerpf(_modelo.rotation.x, inclinacion, suavizado)
