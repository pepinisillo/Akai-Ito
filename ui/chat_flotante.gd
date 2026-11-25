class_name ChatFlotante
extends VBoxContainer
## Mensajes flotantes tipo celular: burbujas con ícono y nombre que se apilan
## en un costado y se van solas. No pausan el juego.

const DURACION := 6.0
const DESVANECER := 0.6
const MAXIMO := 4
const ANCHO_TEXTO := 320.0
const TAMANO_ICONO := Vector2(38, 38)


func agregar(nombre: String, color: Color, texto: String) -> void:
	while get_child_count() >= MAXIMO:
		var vieja := get_child(0)
		remove_child(vieja)
		vieja.queue_free()

	var burbuja := _crear_burbuja(nombre, color, texto)
	add_child(burbuja)
	burbuja.modulate.a = 0.0
	var animacion := burbuja.create_tween()
	animacion.tween_property(burbuja, "modulate:a", 1.0, 0.2)
	animacion.tween_interval(DURACION)
	animacion.tween_property(burbuja, "modulate:a", 0.0, DESVANECER)
	animacion.tween_callback(burbuja.queue_free)


func _crear_burbuja(nombre: String, color: Color, texto: String) -> PanelContainer:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.06, 0.06, 0.08, 0.85)
	estilo.border_color = color
	estilo.border_width_left = 4
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(10)

	var burbuja := PanelContainer.new()
	burbuja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burbuja.add_theme_stylebox_override("panel", estilo)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	burbuja.add_child(fila)
	fila.add_child(_crear_icono(nombre, color))

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 2)
	fila.add_child(columna)

	var etiqueta_nombre := Label.new()
	etiqueta_nombre.text = nombre
	etiqueta_nombre.modulate = color
	etiqueta_nombre.add_theme_font_size_override("font_size", 15)
	columna.add_child(etiqueta_nombre)

	var etiqueta_texto := Label.new()
	etiqueta_texto.text = texto
	etiqueta_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_texto.custom_minimum_size.x = ANCHO_TEXTO
	etiqueta_texto.add_theme_font_size_override("font_size", 18)
	columna.add_child(etiqueta_texto)
	return burbuja


## Ícono provisional: círculo del color del personaje con su inicial.
func _crear_icono(nombre: String, color: Color) -> Control:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color.darkened(0.35)
	estilo.set_corner_radius_all(int(TAMANO_ICONO.x / 2.0))
	var icono := PanelContainer.new()
	icono.custom_minimum_size = TAMANO_ICONO
	icono.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icono.add_theme_stylebox_override("panel", estilo)
	var inicial := Label.new()
	inicial.text = nombre.left(1)
	inicial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inicial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inicial.add_theme_font_size_override("font_size", 20)
	icono.add_child(inicial)
	return icono
