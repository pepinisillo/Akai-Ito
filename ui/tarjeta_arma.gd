class_name TarjetaArma
extends PanelContainer
## Tarjeta con las estadísticas de un arma. Si recibe otra arma para comparar,
## muestra junto a cada valor la diferencia en porcentaje: verde si mejora,
## rojo si empeora.

const COLOR_MEJOR := Color(0.4, 0.9, 0.45)
const COLOR_PEOR := Color(0.95, 0.35, 0.3)
const COLOR_IGUAL := Color(0.6, 0.6, 0.6)
const COLOR_ETIQUETA := Color(0.75, 0.75, 0.75)
## Diferencias menores a este porcentaje se muestran como iguales.
const UMBRAL_IGUAL := 0.5

@onready var _nombre: Label = $Contenido/Nombre
@onready var _subtitulo: Label = $Contenido/Subtitulo
@onready var _filas: GridContainer = $Contenido/Filas
@onready var _efecto: Label = $Contenido/Efecto
@onready var _indicacion: Label = $Contenido/Indicacion

var _estilo: StyleBoxFlat


func _ready() -> void:
	# Copia propia del estilo para cambiar el color del borde sin afectar a otras tarjetas.
	_estilo = (get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	add_theme_stylebox_override("panel", _estilo)


func mostrar(datos: DatosArma, comparar_con: DatosArma = null, indicacion := "") -> void:
	var color := datos.color()
	_nombre.text = datos.nombre
	_nombre.modulate = color
	_estilo.border_color = color
	_subtitulo.text = "%s  ·  %s  ·  Nivel %d" % [
		datos.rareza.nombre if datos.rareza else "Común",
		datos.fabricante.nombre if datos.fabricante else "Sin fabricante",
		datos.nivel]

	for hijo in _filas.get_children():
		_filas.remove_child(hijo)
		hijo.queue_free()
	var otras := _filas_de(comparar_con) if comparar_con and comparar_con != datos else []
	var propias := _filas_de(datos)
	for i in propias.size():
		_agregar_fila(propias[i], otras[i] if not otras.is_empty() else {})

	_efecto.visible = datos.efecto != null
	if datos.efecto:
		_efecto.text = "%s: %s" % [datos.efecto.nombre, datos.efecto.descripcion]
		_efecto.modulate = color.lightened(0.3)
	_indicacion.visible = indicacion != ""
	_indicacion.text = indicacion


## Cada fila: nombre, valor para comparar, texto mostrado y si más es mejor.
func _filas_de(d: DatosArma) -> Array[Dictionary]:
	var dano_texto := DatosArma.formato(d.dano) + (" ×%d" % d.perdigones if d.perdigones > 1 else "")
	return [
		{"nombre": "Daño", "valor": d.dano * d.perdigones, "texto": dano_texto, "mas_es_mejor": true},
		{"nombre": "Daño por segundo", "valor": d.dano_por_segundo(), "texto": DatosArma.formato(d.dano_por_segundo()), "mas_es_mejor": true},
		{"nombre": "Cadencia", "valor": d.disparos_por_segundo, "texto": DatosArma.formato(d.disparos_por_segundo, 1) + " /s", "mas_es_mejor": true},
		{"nombre": "Cargador", "valor": float(d.cargador), "texto": str(d.cargador), "mas_es_mejor": true},
		{"nombre": "Recarga", "valor": d.tiempo_recarga, "texto": DatosArma.formato(d.tiempo_recarga, 2) + " s", "mas_es_mejor": false},
		{"nombre": "Dispersión", "valor": d.dispersion_grados, "texto": DatosArma.formato(d.dispersion_grados, 2) + "°", "mas_es_mejor": false},
		{"nombre": "Zoom", "valor": d.zoom, "texto": "×" + DatosArma.formato(d.zoom, 1), "mas_es_mejor": true},
	]


func _agregar_fila(fila: Dictionary, otra: Dictionary) -> void:
	var etiqueta := _crear_etiqueta(fila.nombre, COLOR_ETIQUETA)
	var valor := _crear_etiqueta(fila.texto, Color.WHITE)
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var diferencia := _crear_etiqueta("", COLOR_IGUAL)
	diferencia.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	diferencia.custom_minimum_size.x = 70

	if not otra.is_empty() and otra.valor != 0.0:
		var porcentaje: float = (fila.valor - otra.valor) / otra.valor * 100.0
		if absf(porcentaje) < UMBRAL_IGUAL:
			diferencia.text = "="
		else:
			var mejora: bool = (porcentaje > 0.0) == fila.mas_es_mejor
			diferencia.text = "%s%d %%" % ["+" if porcentaje > 0.0 else "−", roundi(absf(porcentaje))]
			diferencia.modulate = COLOR_MEJOR if mejora else COLOR_PEOR

	_filas.add_child(etiqueta)
	_filas.add_child(valor)
	_filas.add_child(diferencia)


func _crear_etiqueta(texto: String, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.modulate = color
	etiqueta.add_theme_font_size_override("font_size", 16)
	etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	etiqueta.add_theme_constant_override("outline_size", 6)
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return etiqueta
