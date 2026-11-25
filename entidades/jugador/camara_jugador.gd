class_name CamaraJugador
extends Camera3D
## Retroceso y sacudida de la cámara del jugador.
##
## El retroceso gira la cámara respecto a la cabeza, así que también mueve la
## puntería, y se recupera solo. La sacudida desplaza la imagen sin cambiar
## hacia dónde se apunta.

## Desplazamiento máximo de la sacudida, en metros.
@export var amplitud_sacudida := 0.04
## Cuánta sacudida se pierde por segundo.
@export var disipacion_sacudida := 3.0

var _retroceso := Vector2.ZERO  # x: grados hacia arriba, y: grados a los lados
var _recuperacion := 9.0
var _trauma := 0.0


func aplicar_disparo(datos: DatosArma) -> void:
	_retroceso.x += datos.retroceso_vertical
	_retroceso.y += randf_range(-1.0, 1.0) * datos.retroceso_horizontal
	_recuperacion = datos.recuperacion_retroceso
	_trauma = minf(_trauma + datos.sacudida, 1.0)


func _process(delta: float) -> void:
	_retroceso = _retroceso.lerp(Vector2.ZERO, 1.0 - exp(-_recuperacion * delta))
	rotation_degrees = Vector3(_retroceso.x, _retroceso.y, 0.0)

	# Elevar el trauma al cuadrado hace que los golpes pequeños apenas se noten.
	_trauma = maxf(_trauma - disipacion_sacudida * delta, 0.0)
	var fuerza := _trauma * _trauma * amplitud_sacudida
	h_offset = randf_range(-1.0, 1.0) * fuerza
	v_offset = randf_range(-1.0, 1.0) * fuerza
