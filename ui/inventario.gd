class_name InventarioHud
extends HBoxContainer
## Las 4 ranuras de armas en el HUD. El borde lleva el color de la rareza
## y la ranura activa se ve más clara.

const TAMANO_RANURA := Vector2(118, 58)
const FONDO_ACTIVA := Color(0.22, 0.22, 0.24, 0.92)
const FONDO_INACTIVA := Color(0.05, 0.05, 0.06, 0.7)
const BORDE_VACIA := Color(0.3, 0.3, 0.3, 0.8)

var _ranuras: Array[PanelContainer] = []


func _ready() -> void:
	for i in InventarioArmas.RANURAS:
		_ranuras.append(_crear_ranura(i))


func mostrar(armas: Array[DatosArma], activa: int) -> void:
	for i in _ranuras.size():
		var arma := armas[i] if i < armas.size() else null
		var ranura := _ranuras[i]
		var estilo := ranura.get_theme_stylebox("panel") as StyleBoxFlat
		estilo.bg_color = FONDO_ACTIVA if i == activa else FONDO_INACTIVA
		estilo.border_color = arma.color() if arma else BORDE_VACIA
		var nombre := ranura.get_node("Contenido/Nombre") as Label
		nombre.text = (arma.tipo.nombre if arma.tipo else arma.nombre) if arma else "—"
		ranura.modulate.a = 1.0 if i == activa else 0.75


func _crear_ranura(indice: int) -> PanelContainer:
	var estilo := StyleBoxFlat.new()
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(4)
	estilo.set_content_margin_all(6)

	var ranura := PanelContainer.new()
	ranura.custom_minimum_size = TAMANO_RANURA
	ranura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ranura.add_theme_stylebox_override("panel", estilo)

	var contenido := VBoxContainer.new()
	contenido.name = "Contenido"
	contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ranura.add_child(contenido)

	var numero := Label.new()
	numero.text = str(indice + 1)
	numero.add_theme_font_size_override("font_size", 13)
	numero.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	contenido.add_child(numero)

	var nombre := Label.new()
	nombre.name = "Nombre"
	nombre.text = "—"
	nombre.add_theme_font_size_override("font_size", 15)
	nombre.add_theme_color_override("font_outline_color", Color.BLACK)
	nombre.add_theme_constant_override("outline_size", 6)
	nombre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	contenido.add_child(nombre)

	add_child(ranura)
	return ranura
