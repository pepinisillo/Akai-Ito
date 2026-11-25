class_name ArbolHabilidades
extends CanvasLayer
## Pantalla del árbol de habilidades. Se abre y se cierra con «arbol_habilidades»
## y detiene el juego mientras está abierta. Los botones se generan a partir de
## datos/progresion/progresion.tres: una columna por rama, una fila por mejora.

const COLOR_DISPONIBLE := Color(1, 0.85, 0.4)
const COLOR_COMPRADA := Color(0.45, 1, 0.6)
const COLOR_BLOQUEADA := Color(0.5, 0.5, 0.5)

@onready var _info: Label = %Info
@onready var _ramas: HBoxContainer = %Ramas


func _ready() -> void:
	visible = false
	Partida.mejoras_cambiadas.connect(_actualizar)
	Partida.nivel_subido.connect(func(_n: int) -> void: _actualizar())


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("arbol_habilidades"):
		return
	if not visible and (Dialogos.en_escena() or get_tree().paused):
		return
	get_viewport().set_input_as_handled()
	_alternar()


func _alternar() -> void:
	visible = not visible
	get_tree().paused = visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
	if visible:
		_actualizar()
	else:
		Input.action_release("disparar")


func _actualizar() -> void:
	_info.text = "Nivel %d   ·   Experiencia %d / %d   ·   Puntos: %d" % [
		Partida.nivel, Partida.experiencia, Partida.experiencia_necesaria(), Partida.puntos]
	for hijo in _ramas.get_children():
		_ramas.remove_child(hijo)
		hijo.queue_free()
	var progresion := Partida.PROGRESION
	for rama in progresion.nombres_ramas.size():
		var columna := VBoxContainer.new()
		columna.custom_minimum_size.x = 330
		columna.add_theme_constant_override("separation", 10)
		var titulo := Label.new()
		titulo.text = progresion.nombres_ramas[rama]
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo.add_theme_font_size_override("font_size", 24)
		columna.add_child(titulo)
		var mejoras := progresion.mejoras.filter(func(m: DatosMejora) -> bool: return m.rama == rama)
		mejoras.sort_custom(func(a: DatosMejora, b: DatosMejora) -> bool: return a.fila < b.fila)
		for mejora: DatosMejora in mejoras:
			columna.add_child(_crear_boton(mejora))
		_ramas.add_child(columna)


func _crear_boton(mejora: DatosMejora) -> Button:
	var rango := Partida.rango(mejora)
	var siguiente := mini(rango + 1, mejora.rangos)
	var boton := Button.new()
	boton.name = mejora.id
	boton.custom_minimum_size = Vector2(330, 84)
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boton.add_theme_font_size_override("font_size", 16)
	var descripcion := mejora.descripcion % mejora.texto_valor(siguiente)
	boton.text = "%s   %d/%d\n%s" % [mejora.nombre, rango, mejora.rangos, descripcion]
	if not Partida.requisito_cumplido(mejora):
		boton.text += "\nRequiere: %s" % mejora.requisito.nombre
	boton.disabled = not Partida.puede_mejorar(mejora)
	var color := COLOR_COMPRADA if rango >= mejora.rangos else (COLOR_DISPONIBLE if not boton.disabled else COLOR_BLOQUEADA)
	boton.add_theme_color_override("font_color", color)
	boton.add_theme_color_override("font_disabled_color", color)
	boton.pressed.connect(func() -> void: Partida.mejorar(mejora))
	return boton
