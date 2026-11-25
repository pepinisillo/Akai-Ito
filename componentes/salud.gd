class_name Salud
extends Node
## Vida de una entidad. Lo usan el jugador, los enemigos, el compañero y los objetivos.

signal cambio(actual: float, maxima: float)
signal dano_recibido(cantidad: float, es_critico: bool)
signal murio

@export var vida_maxima := 100.0

var actual: float
var muerto := false


func _ready() -> void:
	actual = vida_maxima


## Fija una vida máxima nueva y llena la vida. La entidad la toma de sus datos.
func configurar(maxima: float) -> void:
	vida_maxima = maxima
	actual = maxima
	muerto = false
	cambio.emit(actual, vida_maxima)


func recibir_dano(cantidad: float, es_critico := false) -> void:
	if muerto or cantidad <= 0.0:
		return
	actual = maxf(actual - cantidad, 0.0)
	dano_recibido.emit(cantidad, es_critico)
	cambio.emit(actual, vida_maxima)
	if actual == 0.0:
		muerto = true
		murio.emit()


func curar(cantidad: float) -> void:
	if muerto or cantidad <= 0.0:
		return
	actual = minf(actual + cantidad, vida_maxima)
	cambio.emit(actual, vida_maxima)


func proporcion() -> float:
	return actual / vida_maxima
