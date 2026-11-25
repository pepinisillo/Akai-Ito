class_name JoystickVirtual
extends Control
## Palanca virtual: arrastrar el dedo dentro del círculo mueve al personaje,
## con más fuerza cuanto más lejos del centro. Pulsa las mismas acciones de
## movimiento del Mapa de entrada que el teclado.

## Fracción del radio en la que no se mueve, para evitar derivas.
const ZONA_MUERTA := 0.15
const ACCIONES := {
	"mover_derecha": Vector2.RIGHT, "mover_izquierda": Vector2.LEFT,
	"mover_atras": Vector2.DOWN, "mover_adelante": Vector2.UP,
}

@export var radio := 90.0

var _dedo := -1
var _desplazamiento := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		if evento.pressed and _dedo == -1:
			_dedo = evento.index
			_mover(evento.position)
		elif not evento.pressed and evento.index == _dedo:
			_dedo = -1
			_mover(size / 2.0)
		accept_event()
	elif evento is InputEventScreenDrag and evento.index == _dedo:
		_mover(evento.position)
		accept_event()


func _mover(posicion: Vector2) -> void:
	_desplazamiento = ((posicion - size / 2.0) / radio).limit_length(1.0)
	for accion: String in ACCIONES:
		var fuerza := maxf(_desplazamiento.dot(ACCIONES[accion]), 0.0)
		if fuerza > ZONA_MUERTA:
			Input.action_press(accion, fuerza)
		else:
			Input.action_release(accion)
	queue_redraw()


func _draw() -> void:
	var centro := size / 2.0
	draw_circle(centro, radio, Color(1, 1, 1, 0.1))
	draw_arc(centro, radio, 0.0, TAU, 48, Color(1, 1, 1, 0.4), 3.0)
	draw_circle(centro + _desplazamiento * radio, radio * 0.4, Color(1, 1, 1, 0.35))
