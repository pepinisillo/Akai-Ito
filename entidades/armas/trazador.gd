extends Node3D
## Línea breve que muestra la trayectoria de una bala.

const DURACION := 0.07

var _restante := DURACION


## Estira la línea (una caja de largo 1 en Z) entre los dos puntos.
func colocar(desde: Vector3, hasta: Vector3) -> void:
	var largo := desde.distance_to(hasta)
	if largo < 0.01:
		queue_free()
		return
	global_position = (desde + hasta) / 2.0
	look_at(hasta, Vector3.UP)
	scale = Vector3(1.0, 1.0, largo)


func _process(delta: float) -> void:
	_restante -= delta
	if _restante <= 0.0:
		queue_free()
