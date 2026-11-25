class_name NumeroDano
extends Label3D
## Número de daño que sube y se desvanece donde impactó la bala.
## Los críticos salen más grandes, amarillos y con signo de exclamación.

const DURACION := 0.8
const SUBIDA := 1.1
const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_CRITICO := Color(1, 0.85, 0.2)


func mostrar(cantidad: float, critico: bool) -> void:
	text = str(roundi(cantidad)) + ("!" if critico else "")
	modulate = COLOR_CRITICO if critico else COLOR_NORMAL
	font_size = 56 if critico else 40
	var deriva := Vector3(randf_range(-0.3, 0.3), SUBIDA, randf_range(-0.3, 0.3))
	var animacion := create_tween().set_parallel()
	animacion.tween_property(self, "position", position + deriva, DURACION) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	animacion.tween_property(self, "modulate:a", 0.0, DURACION * 0.5).set_delay(DURACION * 0.5)
	animacion.chain().tween_callback(queue_free)
