class_name MenuInicio
extends Control
## Pantalla de inicio: título, subtítulo y elección de misión.

const MISION_1 := "res://arenas/mision_1/arena_mision_1.tscn"
const ARENA_PRUEBA := "res://arenas/prueba/arena_prueba.tscn"

@onready var _boton_mision: Button = %BotonMision1


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	%BotonMision1.pressed.connect(_jugar.bind(MISION_1, "yuu"))
	%BotonMision1Mika.pressed.connect(_jugar.bind(MISION_1, "mika"))
	%BotonPrueba.pressed.connect(_jugar.bind(ARENA_PRUEBA, "yuu"))
	%BotonSalir.pressed.connect(get_tree().quit)
	_boton_mision.grab_focus()


func _jugar(escena: String, personaje: String) -> void:
	Partida.personaje = personaje
	get_tree().change_scene_to_file(escena)
