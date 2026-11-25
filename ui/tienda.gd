class_name Tienda
extends CanvasLayer
## Pantalla de la máquina expendedora. Detiene el juego mientras está abierta.
## Cada arma a la venta se muestra con su tarjeta, comparada con la equipada.
## Se cierra con el botón, con «pausa» o con «interactuar».

const TARJETA := preload("res://ui/tarjeta_arma.tscn")
const ANCHO_TARJETA := 300.0

var _maquina: MaquinaExpendedora
var _jugador: Node

@onready var _armas: HBoxContainer = %Armas
@onready var _dinero: Label = %Dinero
@onready var _mensaje: Label = %Mensaje


func _ready() -> void:
	visible = false
	%Municion.pressed.connect(func() -> void:
		_resultado(_maquina.comprar_municion(_jugador), "Munición repuesta", "La munición ya está llena"))
	%Vial.pressed.connect(func() -> void:
		_resultado(_maquina.comprar_vial(_jugador), "Vial tomado", "No hace falta un vial ahora"))
	%Vender.pressed.connect(func() -> void:
		_resultado(_maquina.vender_arma(_jugador), "Arma vendida", "No se puede vender la única arma"))
	%Cerrar.pressed.connect(cerrar)
	Partida.dinero_cambiado.connect(func(_t: int) -> void:
		if visible: _actualizar())


func _input(evento: InputEvent) -> void:
	if visible and (evento.is_action_pressed("pausa") or evento.is_action_pressed("interactuar")):
		get_viewport().set_input_as_handled()
		cerrar()


func abrir(maquina: MaquinaExpendedora, jugador: Node) -> void:
	_maquina = maquina
	_jugador = jugador
	if not _maquina.surtido_cambiado.is_connected(_actualizar):
		_maquina.surtido_cambiado.connect(_actualizar)
	_mensaje.text = ""
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_actualizar()
	%Cerrar.grab_focus()


func cerrar() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Que el clic usado en la tienda no se convierta en un disparo.
	Input.action_release("disparar")


func _actualizar() -> void:
	if _maquina == null:
		return
	var datos := _maquina.datos
	var equipada: DatosArma = _jugador.arma_equipada()
	_dinero.text = "¥ %d" % Partida.dinero
	for hijo in _armas.get_children():
		_armas.remove_child(hijo)
		hijo.queue_free()
	for i in _maquina.en_venta.size():
		_llenar_columna(i, _maquina.en_venta[i], equipada)
	%Municion.text = "Munición  ¥ %d" % datos.precio_municion
	%Municion.disabled = Partida.dinero < datos.precio_municion
	%Vial.text = "Vial de sangre  ¥ %d" % datos.precio_vial
	%Vial.disabled = Partida.dinero < datos.precio_vial
	%Vender.text = "Vender %s  + ¥ %d" % [equipada.nombre, datos.precio_venta(equipada)]
	%Vender.disabled = _jugador.cantidad_armas() < 2


## La columna entra al árbol antes de llenarse: la tarjeta necesita su _ready.
func _llenar_columna(indice: int, arma: DatosArma, equipada: DatosArma) -> void:
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	_armas.add_child(columna)
	if arma == null:
		var vendida := Label.new()
		vendida.text = "Vendida"
		vendida.custom_minimum_size = Vector2(ANCHO_TARJETA, 120)
		vendida.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vendida.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vendida.modulate = Color(0.6, 0.6, 0.6)
		columna.add_child(vendida)
		return
	var tarjeta: TarjetaArma = TARJETA.instantiate()
	tarjeta.custom_minimum_size.x = ANCHO_TARJETA
	columna.add_child(tarjeta)
	tarjeta.mostrar(arma, equipada)
	var precio := _maquina.datos.precio(arma)
	var boton := Button.new()
	boton.custom_minimum_size.y = 40
	boton.text = "Comprar  ¥ %d" % precio
	boton.disabled = Partida.dinero < precio
	boton.pressed.connect(func() -> void:
		var cabia: bool = _jugador.cantidad_armas() < InventarioArmas.RANURAS
		_resultado(_maquina.comprar_arma(indice, _jugador),
			"Comprada" if cabia else "Inventario lleno: el arma quedó junto a la máquina",
			"No alcanza el dinero"))
	columna.add_child(boton)


func _resultado(exito: bool, texto_exito: String, texto_fallo: String) -> void:
	_mensaje.text = texto_exito if exito else texto_fallo
	_mensaje.modulate = Color(0.5, 1, 0.55) if exito else Color(1, 0.45, 0.4)
	_actualizar()
