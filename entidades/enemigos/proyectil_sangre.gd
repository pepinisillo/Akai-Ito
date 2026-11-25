class_name ProyectilSangre
extends Node3D
## Proyectil lento del jefe. Avanza en línea recta y comprueba con un rayo el
## tramo recorrido en cada cuadro, así no atraviesa nada aunque vaya rápido.

## Capas 1 (mundo), 2 (jugador) y 3 (compañero).
const MASCARA := 0b111
const DURACION_MAXIMA := 5.0

var _velocidad := Vector3.ZERO
var _dano := 0.0
var _excluir: Array[RID] = []
var _restante := DURACION_MAXIMA


func disparar(origen: Vector3, direccion: Vector3, rapidez: float, dano: float, excluir: Array[RID]) -> void:
	global_position = origen
	_velocidad = direccion.normalized() * rapidez
	_dano = dano
	_excluir = excluir


func _physics_process(delta: float) -> void:
	_restante -= delta
	if _restante <= 0.0:
		queue_free()
		return
	var siguiente := global_position + _velocidad * delta
	var consulta := PhysicsRayQueryParameters3D.create(global_position, siguiente, MASCARA, _excluir)
	var resultado := get_world_3d().direct_space_state.intersect_ray(consulta)
	if resultado.is_empty():
		global_position = siguiente
		return
	if resultado.collider.has_method("recibir_dano"):
		resultado.collider.recibir_dano(_dano)
	queue_free()
