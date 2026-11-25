class_name Hud
extends CanvasLayer
## Interfaz en pantalla: mira, vida, munición y avisos.

const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_VACIO := Color(0.9, 0.25, 0.2)
## Opacidad del destello rojo al recibir daño, y cuánto se desvanece por segundo.
const OPACIDAD_DANO := 0.35
const DESVANECER_DANO := 1.5

@onready var _cargador: Label = $Municion/Cargador
@onready var _reserva: Label = $Municion/Reserva
@onready var _aviso: Label = $AvisoRecarga
@onready var _vida: ProgressBar = $Vida
@onready var _texto_vida: Label = $Vida/Texto
@onready var _destello_dano: ColorRect = $DestelloDano
@onready var _derribado: Label = $Derribado


func _ready() -> void:
	_aviso.visible = false
	_derribado.visible = false
	_destello_dano.color.a = 0.0


func _process(delta: float) -> void:
	_destello_dano.color.a = maxf(_destello_dano.color.a - DESVANECER_DANO * delta, 0.0)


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
