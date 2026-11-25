class_name ResumenMision
extends CanvasLayer
## Pantalla de resultados al superar una misión: tiempo, bajas, daño, dinero y
## derribos. Detiene el juego hasta que se pulsa «Continuar».

signal continuar

@onready var _filas: GridContainer = %Filas
@onready var _record: Label = %Record


func _ready() -> void:
	visible = false
	%Continuar.pressed.connect(_cerrar)


## estadisticas: lista de pares [nombre, valor ya escrito como texto].
func mostrar(estadisticas: Array, record: bool) -> void:
	for hijo in _filas.get_children():
		hijo.queue_free()
	for fila: Array in estadisticas:
		_filas.add_child(_etiqueta(fila[0], HORIZONTAL_ALIGNMENT_LEFT, Color(0.75, 0.75, 0.8)))
		_filas.add_child(_etiqueta(fila[1], HORIZONTAL_ALIGNMENT_RIGHT, Color.WHITE))
	_record.visible = record
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Continuar.grab_focus()


func _cerrar() -> void:
	visible = false
	get_tree().paused = false
	continuar.emit()


func _etiqueta(texto: String, alineacion: HorizontalAlignment, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.horizontal_alignment = alineacion
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_size_override("font_size", 20)
	return etiqueta


## 125.4 → «2:05».
static func formato_tiempo(segundos: float) -> String:
	var total := int(segundos)
	return "%d:%02d" % [total / 60, total % 60]
