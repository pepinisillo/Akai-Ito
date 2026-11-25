class_name BurbujaMundo
extends Label3D
## Frase sobre la cabeza de un personaje cuando dice algo y el jugador está cerca.

const DURACION := 4.0
const DISTANCIA_MAXIMA := 15.0

## Clave de quien habla en los diálogos («mika»). La fija el personaje.
var id_hablante := ""

var _restante := 0.0


func _ready() -> void:
	visible = false
	Dialogos.mensaje.connect(_al_recibir_mensaje)


func _process(delta: float) -> void:
	if _restante > 0.0:
		_restante -= delta
		visible = _restante > 0.0


func _al_recibir_mensaje(habla: String, texto: String) -> void:
	if habla != id_hablante:
		return
	var jugador := get_tree().get_first_node_in_group("jugador") as Node3D
	if jugador and jugador.global_position.distance_to(global_position) > DISTANCIA_MAXIMA:
		return
	text = texto
	_restante = DURACION
	visible = true
