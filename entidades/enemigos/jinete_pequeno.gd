class_name JinetePequeno
extends EnemigoCuerpoACuerpo
## Jinete pequeño: rápido y frágil. Cada uno se acerca desde un ángulo propio
## alrededor del objetivo, así que un grupo lo rodea en lugar de llegar en fila.

## Ángulo de aproximación, sorteado al aparecer.
var _angulo_rodeo := randf() * TAU


func _punto_de_persecucion() -> Vector3:
	var objetivo := _objetivo.global_position
	# Ya cerca, va directo a atacar.
	if datos.radio_rodeo <= 0.0 or _distancia_al_objetivo() < datos.radio_rodeo * 1.3:
		return objetivo
	return objetivo + Vector3(cos(_angulo_rodeo), 0.0, sin(_angulo_rodeo)) * datos.radio_rodeo
