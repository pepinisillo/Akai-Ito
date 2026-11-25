class_name MenuPausa
extends CanvasLayer
## Menú de pausa: se abre y cierra con la acción «pausa» (Esc). No se abre si
## el juego ya está detenido por otra pantalla (escena de conversación, árbol).

const MENU_INICIO := "res://ui/menu_inicio.tscn"

@onready var _botones: Control = $Panel
@onready var _opciones: PanelOpciones = $PanelOpciones


func _ready() -> void:
	visible = false
	_opciones.visible = false
	%Continuar.pressed.connect(cerrar)
	%Opciones.pressed.connect(func() -> void:
		_botones.visible = false
		_opciones.mostrar())
	_opciones.cerrado.connect(func() -> void:
		_botones.visible = true
		%Opciones.grab_focus())
	%VolverMenu.pressed.connect(_volver_al_menu)
	%Salir.pressed.connect(func() -> void: get_tree().quit())


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("pausa"):
		return
	if visible:
		get_viewport().set_input_as_handled()
		cerrar()
	elif not get_tree().paused:
		get_viewport().set_input_as_handled()
		abrir()


func abrir() -> void:
	visible = true
	_botones.visible = true
	_opciones.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Continuar.grab_focus()


func cerrar() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.action_release("disparar")


func _volver_al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_INICIO)
