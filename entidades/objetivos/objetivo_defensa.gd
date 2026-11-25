class_name ObjetivoDefensa
extends StaticBody3D
## Objeto con vida que hay que proteger. Está en el grupo «aliados», así que
## los enemigos lo eligen como blanco, y con preferencia (factor_prioridad).
## Si su vida llega a 0, la misión se pierde.
##
## El origen del nodo es el punto frente al que se colocan los atacantes; el
## cuerpo queda detrás.

const DURACION_DESTELLO := 0.08

@export var datos: DatosObjetivo

@onready var _salud: Salud = $Salud
@onready var _modelo: Node3D = $Modelo
@onready var _material_golpe: Material = preload("res://entidades/enemigos/material_golpe.tres")

var _destello := 0.0
var _peligro_avisado := false


func _ready() -> void:
	_salud.configurar(datos.vida)
	_salud.cambio.connect(_al_cambiar_vida)
	_salud.dano_recibido.connect(func(_c: float, _crit: bool) -> void: _destello = DURACION_DESTELLO)
	_salud.murio.connect(_al_caer)
	_al_cambiar_vida.call_deferred(_salud.actual, _salud.vida_maxima)


func _process(delta: float) -> void:
	if _destello <= 0.0:
		return
	_destello -= delta
	var material := _material_golpe if _destello > 0.0 else null
	for malla in _modelo.find_children("*", "GeometryInstance3D", true, false):
		malla.material_overlay = material


func recibir_dano(cantidad: float) -> void:
	_salud.recibir_dano(cantidad)


func puede_ser_objetivo() -> bool:
	return not _salud.muerto


func factor_prioridad() -> float:
	return datos.factor_prioridad


func _al_cambiar_vida(actual: float, maxima: float) -> void:
	Eventos.objetivo_vida.emit(datos.nombre, actual, maxima)
	if not _peligro_avisado and actual > 0.0 and actual / maxima <= datos.umbral_peligro:
		_peligro_avisado = true
		Eventos.objetivo_en_peligro.emit()


func _al_caer() -> void:
	Eventos.objetivo_destruido.emit()
	var animacion := create_tween()
	animacion.tween_property(_modelo, "position:y", -4.0, 1.2).set_ease(Tween.EASE_IN)
