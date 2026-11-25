extends Node3D
## Marca de bala en una superficie. Se encoge y desaparece tras unos segundos.

const DURACION := 4.0

var _restante := DURACION


func _process(delta: float) -> void:
	_restante -= delta
	if _restante <= 0.0:
		queue_free()
	elif _restante < 1.0:
		scale = Vector3.ONE * _restante
