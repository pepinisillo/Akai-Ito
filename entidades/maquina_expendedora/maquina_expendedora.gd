class_name MaquinaExpendedora
extends StaticBody3D
## Máquina expendedora: vende armas generadas, munición y viales, y compra el
## arma que se tiene en la mano. Solo abre fuera del combate (antes de la
## primera oleada, entre oleadas y al final); cada oleada superada renueva las
## armas a la venta.

signal surtido_cambiado

const COLOR_ABIERTA := Color(0.3, 1.0, 0.45)
const COLOR_CERRADA := Color(1.0, 0.2, 0.2)
## Distancia delante de la máquina a la que cae un arma que no cabe.
const DISTANCIA_ENTREGA := 1.3

@export var datos: DatosTienda
@export var escena_botin: PackedScene

## Armas a la venta; null en las ranuras ya vendidas.
var en_venta: Array[DatosArma] = []
var abierta := true

@onready var _tienda: Tienda = $Tienda
@onready var _pantalla: MeshInstance3D = $Pantalla
@onready var _letrero: Label3D = $Letrero


func _ready() -> void:
	renovar()
	_cambiar_abierta(true)
	Eventos.oleada_iniciada.connect(func(_n: int, _t: int) -> void: _cambiar_abierta(false))
	Eventos.oleada_terminada.connect(func(_n: int, _t: int) -> void:
		renovar()
		_cambiar_abierta(true))
	Eventos.jefe_aparecido.connect(func(_j: Node3D) -> void: _cambiar_abierta(false))
	Eventos.asedio_iniciado.connect(func(_d: float) -> void: _cambiar_abierta(false))
	Eventos.jefe_derrotado.connect(_cambiar_abierta.bind(true))
	Eventos.arena_superada.connect(_cambiar_abierta.bind(true))


func renovar() -> void:
	en_venta.clear()
	for i in datos.armas_en_venta:
		en_venta.append(GeneradorArmas.generar(datos.catalogo, datos.nivel_armas))
	surtido_cambiado.emit()


func abrir(jugador: Node) -> void:
	if abierta:
		_tienda.abrir(self, jugador)


## Cobra y entrega un arma. Si el inventario está lleno, el arma cae delante
## de la máquina para cambiarla por otra como cualquier botín.
func comprar_arma(indice: int, jugador: Node) -> bool:
	var arma := en_venta[indice]
	if arma == null or not Partida.gastar(datos.precio(arma)):
		return false
	en_venta[indice] = null
	if not jugador.recibir_arma(arma):
		_soltar_delante(arma)
	surtido_cambiado.emit()
	Sonido.reproducir("dinero")
	return true


func comprar_municion(jugador: Node) -> bool:
	if not jugador.puede_recoger(DatosRecogible.Tipo.MUNICION) \
			or not Partida.gastar(datos.precio_municion):
		return false
	jugador.recoger_recogible(DatosRecogible.Tipo.MUNICION, datos.fraccion_municion)
	Sonido.reproducir("recoger")
	return true


func comprar_vial(jugador: Node) -> bool:
	if not jugador.puede_recoger(DatosRecogible.Tipo.VIAL) \
			or not Partida.gastar(datos.precio_vial):
		return false
	jugador.recoger_recogible(DatosRecogible.Tipo.VIAL, datos.vial.cantidad)
	Sonido.reproducir("recoger")
	return true


func vender_arma(jugador: Node) -> bool:
	var vendida: DatosArma = jugador.sacar_arma_equipada()
	if vendida == null:
		return false
	Partida.sumar_dinero(datos.precio_venta(vendida))
	Sonido.reproducir("dinero")
	return true


func _soltar_delante(arma: DatosArma) -> void:
	var botin: BotinArma = escena_botin.instantiate()
	botin.datos = arma
	get_parent().add_child(botin)
	botin.global_position = global_position + global_basis.z * DISTANCIA_ENTREGA


func _cambiar_abierta(valor: bool) -> void:
	abierta = valor
	var color := COLOR_ABIERTA if abierta else COLOR_CERRADA
	(_pantalla.material_override as StandardMaterial3D).emission = color
	(_pantalla.material_override as StandardMaterial3D).albedo_color = color
	_letrero.modulate = color
	_letrero.text = "TIENDA" if abierta else "CERRADA"
	if not abierta:
		_tienda.cerrar()
