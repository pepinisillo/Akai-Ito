class_name Hud
extends CanvasLayer
## Interfaz en pantalla: mira, munición y aviso de recarga.

const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_VACIO := Color(0.9, 0.25, 0.2)

@onready var _cargador: Label = $Municion/Cargador
@onready var _reserva: Label = $Municion/Reserva
@onready var _aviso: Label = $AvisoRecarga


func _ready() -> void:
	_aviso.visible = false


func mostrar_municion(en_cargador: int, en_reserva: int) -> void:
	_cargador.text = str(en_cargador)
	_reserva.text = "/ %d" % en_reserva
	_cargador.modulate = COLOR_VACIO if en_cargador == 0 else COLOR_NORMAL


func mostrar_recarga(_duracion: float) -> void:
	_aviso.visible = true


func ocultar_recarga() -> void:
	_aviso.visible = false
