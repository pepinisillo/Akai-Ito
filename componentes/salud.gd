class_name Salud
extends Node
## Vida de una entidad. Lo usan el jugador, los enemigos, el compañero y los objetivos.

signal cambio(actual: float, maxima: float)
signal dano_recibido(cantidad: float, es_critico: bool)
signal murio

## Segundos entre cada golpe del daño continuo.
const INTERVALO_DANO_CONTINUO := 0.5

@export var vida_maxima := 100.0

var actual: float
var muerto := false

var _continuo_por_segundo := 0.0
var _continuo_restante := 0.0
var _continuo_intervalo := 0.0


func _ready() -> void:
	actual = vida_maxima


func _physics_process(delta: float) -> void:
	if _continuo_restante <= 0.0 or muerto:
		return
	_continuo_restante -= delta
	_continuo_intervalo -= delta
	if _continuo_intervalo <= 0.0:
		_continuo_intervalo += INTERVALO_DANO_CONTINUO
		recibir_dano(_continuo_por_segundo * INTERVALO_DANO_CONTINUO)


## Daño repartido en el tiempo (Maldición). Un efecto nuevo reemplaza al anterior.
func aplicar_dano_continuo(por_segundo: float, duracion: float) -> void:
	if muerto:
		return
	_continuo_por_segundo = por_segundo
	_continuo_restante = duracion
	_continuo_intervalo = INTERVALO_DANO_CONTINUO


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


## Cambia la vida máxima sumando la diferencia a la actual (mejoras de vida).
func cambiar_maximo(nuevo: float) -> void:
	var diferencia := nuevo - vida_maxima
	vida_maxima = nuevo
	if not muerto:
		actual = clampf(actual + diferencia, 1.0, vida_maxima)
	cambio.emit(actual, vida_maxima)


## Vuelve a la vida con la cantidad indicada (al levantar a un aliado derribado).
func revivir(cantidad: float) -> void:
	muerto = false
	actual = clampf(cantidad, 1.0, vida_maxima)
	_continuo_restante = 0.0
	cambio.emit(actual, vida_maxima)


func curar(cantidad: float) -> void:
	if muerto or cantidad <= 0.0:
		return
	actual = minf(actual + cantidad, vida_maxima)
	cambio.emit(actual, vida_maxima)


func proporcion() -> float:
	return actual / vida_maxima
