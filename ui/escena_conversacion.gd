class_name EscenaConversacion
extends CanvasLayer
## Escena de conversación: detiene el juego y muestra a los dos personajes con
## retratos grandes a los lados. Las líneas aparecen una por una, letra por
## letra; «avanzar_dialogo» completa la línea o pasa a la siguiente.
##
## El nodo procesa siempre (process_mode ALWAYS) para seguir funcionando con
## el árbol en pausa.

const SEGUNDOS_POR_LETRA := 0.02
const OPACIDAD_QUIEN_ESCUCHA := 0.4

@onready var _retrato_izquierdo: PanelContainer = $RetratoIzquierdo
@onready var _retrato_derecho: PanelContainer = $RetratoDerecho
@onready var _nombre: Label = $Burbuja/Contenido/Nombre
@onready var _texto: Label = $Burbuja/Contenido/Texto
@onready var _burbuja: PanelContainer = $Burbuja
@onready var _indicacion: Label = $Indicacion

var _lineas: Array = []
var _indice := 0
var _izquierda := ""
var _derecha := ""
var _escribiendo: Tween


func _ready() -> void:
	visible = false
	Dialogos.escena_iniciada.connect(_iniciar)
	_indicacion.text = "[%s] Continuar" % _tecla_de("avanzar_dialogo")


func _unhandled_input(evento: InputEvent) -> void:
	if visible and evento.is_action_pressed("avanzar_dialogo"):
		get_viewport().set_input_as_handled()
		_avanzar()


func _iniciar(lineas: Array, _personajes: Dictionary) -> void:
	_lineas = lineas
	_indice = 0
	# El personaje elegido va a la izquierda; quien le habla, a la derecha.
	_izquierda = Partida.personaje
	_derecha = ""
	for linea: Dictionary in lineas:
		if linea.get("habla") != _izquierda:
			_derecha = linea.get("habla")
			break
	_preparar_retrato(_retrato_izquierdo, _izquierda)
	_preparar_retrato(_retrato_derecho, _derecha)
	_retrato_derecho.visible = _derecha != ""
	visible = true
	get_tree().paused = true
	_mostrar_linea()


func _avanzar() -> void:
	if _escribiendo and _escribiendo.is_running():
		_escribiendo.kill()
		_texto.visible_ratio = 1.0
		return
	_indice += 1
	if _indice >= _lineas.size():
		_terminar()
	else:
		_mostrar_linea()


func _mostrar_linea() -> void:
	var linea: Dictionary = _lineas[_indice]
	var habla: String = linea.get("habla", "")
	_nombre.text = Dialogos.nombre_de(habla)
	_nombre.modulate = Dialogos.color_de(habla)
	_texto.text = linea.get("texto", "")
	_texto.visible_ratio = 0.0
	_retrato_izquierdo.modulate.a = 1.0 if habla == _izquierda else OPACIDAD_QUIEN_ESCUCHA
	_retrato_derecho.modulate.a = 1.0 if habla == _derecha else OPACIDAD_QUIEN_ESCUCHA
	# La burbuja se inclina hacia el lado de quien habla.
	_burbuja.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if habla == _izquierda else Control.SIZE_SHRINK_END
	(_burbuja.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Dialogos.color_de(habla)
	var audio: Variant = linea.get("audio")
	if audio is String and audio != "":
		Sonido.reproducir_voz(audio)
	_escribiendo = create_tween()
	_escribiendo.tween_property(_texto, "visible_ratio", 1.0, _texto.text.length() * SEGUNDOS_POR_LETRA)


func _terminar() -> void:
	visible = false
	Sonido.detener_voz()
	get_tree().paused = false
	# Que el clic usado para avanzar no se convierta en un disparo.
	Input.action_release("disparar")
	Dialogos.terminar_escena()


## Retrato provisional: panel del color del personaje con su inicial y nombre.
func _preparar_retrato(retrato: PanelContainer, id: String) -> void:
	var color := Dialogos.color_de(id)
	(retrato.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = color.darkened(0.5)
	(retrato.get_theme_stylebox("panel") as StyleBoxFlat).border_color = color
	var nombre := Dialogos.nombre_de(id)
	retrato.get_node("Contenido/Inicial").text = nombre.left(1)
	retrato.get_node("Contenido/Nombre").text = nombre


func _tecla_de(accion: String) -> String:
	for evento in InputMap.action_get_events(accion):
		if evento is InputEventKey:
			return evento.as_text_physical_keycode()
	return accion
