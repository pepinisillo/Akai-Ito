class_name MenuInicio
extends Control
## Pantalla de inicio: título, subtítulo y elección de misión.

const MISION_1 := "res://arenas/mision_1/arena_mision_1.tscn"
const MISION_2 := "res://arenas/mision_2/arena_mision_2.tscn"
const ARENA_PRUEBA := "res://arenas/prueba/arena_prueba.tscn"
const PERSONAJES := {"yuu": "Yuu", "mika": "Mika"}

@onready var _boton_mision: Button = %BotonMision1


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	%BotonPersonaje.pressed.connect(_cambiar_personaje)
	%BotonMision1.pressed.connect(_jugar.bind(MISION_1))
	%BotonMision2.pressed.connect(_jugar.bind(MISION_2))
	%BotonPrueba.pressed.connect(_jugar.bind(ARENA_PRUEBA))
	_mostrar_personaje()
	%BotonReiniciar.pressed.connect(_reiniciar_progreso)
	%BotonOpciones.pressed.connect(func() -> void:
		$Contenido.visible = false
		$PanelOpciones.mostrar())
	$PanelOpciones.cerrado.connect(func() -> void:
		$Contenido.visible = true
		%BotonOpciones.grab_focus())
	%BotonSalir.pressed.connect(get_tree().quit)
	_mostrar_progreso()
	_boton_mision.grab_focus()


func _mostrar_progreso() -> void:
	%Progreso.text = "Nivel %d  ·  ¥ %d" % [Partida.nivel, Partida.dinero]


## Borra nivel, mejoras y dinero guardados. Un segundo clic de confirmación evita accidentes.
func _reiniciar_progreso() -> void:
	if %BotonReiniciar.text != "¿Seguro? Clic otra vez":
		%BotonReiniciar.text = "¿Seguro? Clic otra vez"
		return
	Partida.reiniciar()
	%BotonReiniciar.text = "Progreso reiniciado"
	_mostrar_progreso()
	_mostrar_personaje()


func _cambiar_personaje() -> void:
	var claves := PERSONAJES.keys()
	Partida.personaje = claves[(claves.find(Partida.personaje) + 1) % claves.size()]
	_mostrar_personaje()


func _mostrar_personaje() -> void:
	%BotonPersonaje.text = "Personaje: %s" % PERSONAJES.get(Partida.personaje, Partida.personaje)
	_mostrar_mision(%BotonMision1, "Misión 1", "mision_1")
	_mostrar_mision(%BotonMision2, "Misión 2", "mision_2")


## Marca la misión superada con el personaje elegido y su mejor tiempo.
func _mostrar_mision(boton: Button, titulo: String, mision: String) -> void:
	var mejor := Partida.mejor_tiempo(mision)
	boton.text = titulo if mejor < 0.0 else "%s  ✓ %s" % [titulo, ResumenMision.formato_tiempo(mejor)]


func _jugar(escena: String) -> void:
	get_tree().change_scene_to_file(escena)
