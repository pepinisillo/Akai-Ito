class_name PanelOpciones
extends PanelContainer
## Opciones del jugador. Cada cambio se aplica y se guarda al momento.

signal cerrado

@onready var _sensibilidad: HSlider = %Sensibilidad
@onready var _valor_sensibilidad: Label = %ValorSensibilidad
@onready var _volumen: HSlider = %Volumen
@onready var _valor_volumen: Label = %ValorVolumen
@onready var _pantalla_completa: CheckButton = %PantallaCompleta
@onready var _tactiles: CheckButton = %Tactiles


func _ready() -> void:
	_sensibilidad.value = Opciones.sensibilidad
	_volumen.value = Opciones.volumen
	_pantalla_completa.button_pressed = Opciones.pantalla_completa
	_tactiles.button_pressed = Opciones.controles_tactiles
	_actualizar_textos()
	_sensibilidad.value_changed.connect(func(v: float) -> void: _cambiar("sensibilidad", v))
	_volumen.value_changed.connect(func(v: float) -> void: _cambiar("volumen", v))
	_pantalla_completa.toggled.connect(func(v: bool) -> void: _cambiar("pantalla_completa", v))
	_tactiles.toggled.connect(func(v: bool) -> void: _cambiar("controles_tactiles", v))
	%Volver.pressed.connect(func() -> void:
		visible = false
		cerrado.emit())


func mostrar() -> void:
	visible = true
	%Volver.grab_focus()


func _cambiar(opcion: String, valor: Variant) -> void:
	Opciones.set(opcion, valor)
	Opciones.aplicar()
	Opciones.guardar()
	_actualizar_textos()


func _actualizar_textos() -> void:
	_valor_sensibilidad.text = "×%s" % DatosArma.formato(_sensibilidad.value, 2)
	_valor_volumen.text = "%d %%" % roundi(_volumen.value * 100.0)
