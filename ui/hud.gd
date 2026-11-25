class_name Hud
extends CanvasLayer
## Interfaz en pantalla: mira, vida, munición, inventario, tarjeta de botín y avisos.

const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_VACIO := Color(0.9, 0.25, 0.2)
## Opacidad del destello rojo al recibir daño, y cuánto se desvanece por segundo.
const OPACIDAD_DANO := 0.35
const DESVANECER_DANO := 1.5
## Segundos que un anuncio grande queda en pantalla; el último medio segundo se desvanece.
const DURACION_ANUNCIO := 2.5

@onready var _cargador: Label = $Municion/Cargador
@onready var _reserva: Label = $Municion/Reserva
@onready var _aviso: Label = $AvisoRecarga
@onready var _vida: ProgressBar = $Vida
@onready var _texto_vida: Label = $Vida/Texto
@onready var _destello_dano: ColorRect = $DestelloDano
@onready var _derribado: Label = $Derribado
@onready var _tarjeta: TarjetaArma = $Tarjeta
@onready var _inventario: InventarioHud = $Inventario
@onready var _oleada_titulo: Label = $Oleadas/Titulo
@onready var _oleada_detalle: Label = $Oleadas/Detalle
@onready var _anuncio: Label = $Anuncio
@onready var _dinero: Label = $Dinero

var _anuncio_restante := 0.0


func _ready() -> void:
	_aviso.visible = false
	_derribado.visible = false
	_tarjeta.visible = false
	_destello_dano.color.a = 0.0
	_anuncio.modulate.a = 0.0
	_oleada_titulo.text = ""
	_oleada_detalle.text = ""
	Eventos.cuenta_atras_oleada.connect(_al_contar_oleada)
	Eventos.oleada_iniciada.connect(_al_iniciar_oleada)
	Eventos.enemigos_restantes.connect(_al_cambiar_restantes)
	Eventos.oleada_terminada.connect(_al_terminar_oleada)
	Eventos.arena_superada.connect(_al_superar_arena)
	Partida.dinero_cambiado.connect(mostrar_dinero)
	mostrar_dinero(Partida.dinero)


func _process(delta: float) -> void:
	_destello_dano.color.a = maxf(_destello_dano.color.a - DESVANECER_DANO * delta, 0.0)
	if _anuncio_restante > 0.0:
		_anuncio_restante -= delta
		_anuncio.modulate.a = clampf(_anuncio_restante / 0.5, 0.0, 1.0)


func mostrar_dinero(total: int) -> void:
	_dinero.text = "¥ %d" % total


func anunciar(texto: String) -> void:
	_anuncio.text = texto
	_anuncio_restante = DURACION_ANUNCIO
	_anuncio.modulate.a = 1.0


func _al_contar_oleada(segundos: int, siguiente: int, total: int) -> void:
	_oleada_titulo.text = "Oleada %d / %d" % [siguiente, total]
	_oleada_detalle.text = "Empieza en %d" % segundos


func _al_iniciar_oleada(numero: int, total: int) -> void:
	_oleada_titulo.text = "Oleada %d / %d" % [numero, total]
	anunciar("Oleada %d" % numero)


func _al_cambiar_restantes(cantidad: int) -> void:
	_oleada_detalle.text = "Enemigos: %d" % cantidad


func _al_terminar_oleada(numero: int, total: int) -> void:
	if numero < total:
		anunciar("Oleada superada")


func _al_superar_arena() -> void:
	_oleada_titulo.text = "Arena superada"
	_oleada_detalle.text = ""
	anunciar("¡Arena superada!")


func mostrar_vida(actual: float, maxima: float) -> void:
	_vida.max_value = maxima
	_vida.value = actual
	_texto_vida.text = str(ceili(actual))


func mostrar_dano(_cantidad: float, _es_critico: bool) -> void:
	_destello_dano.color.a = OPACIDAD_DANO


func mostrar_derribado() -> void:
	_derribado.visible = true


func mostrar_municion(en_cargador: int, en_reserva: int) -> void:
	_cargador.text = str(en_cargador)
	_reserva.text = "/ %d" % en_reserva
	_cargador.modulate = COLOR_VACIO if en_cargador == 0 else COLOR_NORMAL


func mostrar_recarga(_duracion: float) -> void:
	_aviso.visible = true


func ocultar_recarga() -> void:
	_aviso.visible = false


func mostrar_inventario(armas: Array[DatosArma], activa: int) -> void:
	_inventario.mostrar(armas, activa)


## Tarjeta del arma que se mira en el suelo, comparada con la equipada. null la oculta.
func mostrar_botin(datos: DatosArma, equipada: DatosArma = null, hay_espacio := true) -> void:
	_tarjeta.visible = datos != null
	if datos == null:
		return
	var tecla := _tecla_de("interactuar")
	var indicacion := "[%s] Recoger" % tecla if hay_espacio \
		else "[%s] Cambiar por %s" % [tecla, equipada.nombre]
	_tarjeta.mostrar(datos, equipada, indicacion)


## Nombre de la primera tecla asignada a una acción del Mapa de entrada.
func _tecla_de(accion: String) -> String:
	for evento in InputMap.action_get_events(accion):
		if evento is InputEventKey:
			return evento.as_text_physical_keycode()
	return accion
