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
@onready var _botin: Control = $Botin
@onready var _botin_nombre: Label = $Botin/Nombre
@onready var _botin_estadisticas: Label = $Botin/Estadisticas
@onready var _botin_indicacion: Label = $Botin/Indicacion


func _ready() -> void:
	_aviso.visible = false
	_derribado.visible = false
	_botin.visible = false
	_destello_dano.color.a = 0.0
	_botin_indicacion.text = "[%s] Cambiar por esta arma" % _tecla_de("interactuar")


## Muestra el arma que se está mirando en el suelo, o la oculta con null.
func mostrar_botin(datos: DatosArma) -> void:
	_botin.visible = datos != null
	if datos == null:
		return
	var rareza := datos.rareza.nombre if datos.rareza else "Común"
	_botin_nombre.text = "%s  (%s)" % [datos.nombre, rareza]
	_botin_nombre.modulate = datos.color()
	_botin_estadisticas.text = datos.resumen()


## Nombre de la primera tecla asignada a una acción del Mapa de entrada.
func _tecla_de(accion: String) -> String:
	for evento in InputMap.action_get_events(accion):
		if evento is InputEventKey:
			return evento.as_text_physical_keycode()
	return accion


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
