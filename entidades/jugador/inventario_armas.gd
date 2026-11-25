class_name InventarioArmas
extends Node
## Las armas que lleva el jugador: hasta 4 ranuras, una activa.
## Cada ranura guarda su munición para que cambiar de arma no la recargue.

signal cambio(armas: Array[DatosArma], activa: int)

const RANURAS := 4
## Munición sin usar todavía: el arma se equipa con cargador y reserva llenos.
const MUNICION_LLENA := Vector2i(-1, -1)

var armas: Array[DatosArma] = []
var activa := 0

var _municion: Array[Vector2i] = []


func _init() -> void:
	armas.resize(RANURAS)
	_municion.resize(RANURAS)
	_municion.fill(MUNICION_LLENA)


func iniciar(inicial: DatosArma) -> void:
	armas[0] = inicial
	activa = 0
	_emitir()


func arma_activa() -> DatosArma:
	return armas[activa]


func hay_espacio() -> bool:
	return armas.has(null)


## Guarda el arma en la primera ranura libre. Devuelve la ranura, o -1 si no hay.
func agregar(datos: DatosArma, municion := MUNICION_LLENA) -> int:
	var ranura := armas.find(null)
	if ranura == -1:
		return -1
	armas[ranura] = datos
	_municion[ranura] = municion
	_emitir()
	return ranura


## Pone un arma en la ranura activa y devuelve la que había.
func reemplazar_activa(datos: DatosArma, municion := MUNICION_LLENA) -> DatosArma:
	var anterior := armas[activa]
	armas[activa] = datos
	_municion[activa] = municion
	_emitir()
	return anterior


func cantidad() -> int:
	return RANURAS - armas.count(null)


## Saca el arma activa y pasa a la ranura indicada. Devuelve la que se sacó.
func quitar_activa(nueva_activa: int) -> DatosArma:
	var quitada := armas[activa]
	armas[activa] = null
	_municion[activa] = MUNICION_LLENA
	activa = nueva_activa
	_emitir()
	return quitada


## true si alguna arma guardada (no la activa) tiene la reserva incompleta.
func falta_municion() -> bool:
	for i in RANURAS:
		if i != activa and armas[i] != null and _reserva_incompleta(i):
			return true
	return false


## Repone una fracción de la reserva máxima en las armas guardadas (no la activa).
func agregar_municion(fraccion: float) -> void:
	for i in RANURAS:
		if i == activa or armas[i] == null or not _reserva_incompleta(i):
			continue
		var maxima := armas[i].reserva_maxima
		var reserva := mini(_municion[i].y + ceili(maxima * fraccion), maxima)
		_municion[i] = Vector2i(_municion[i].x, reserva)


func _reserva_incompleta(ranura: int) -> bool:
	var municion := _municion[ranura]
	return municion != MUNICION_LLENA and municion.y < armas[ranura].reserva_maxima


func puede_seleccionar(ranura: int) -> bool:
	return ranura >= 0 and ranura < RANURAS and ranura != activa and armas[ranura] != null


func seleccionar(ranura: int) -> void:
	activa = ranura
	_emitir()


## Siguiente ranura ocupada en la dirección indicada (1 o -1), dando la vuelta.
func vecina(paso: int) -> int:
	for k in range(1, RANURAS):
		var ranura := posmod(activa + paso * k, RANURAS)
		if armas[ranura] != null:
			return ranura
	return activa


func guardar_municion(en_cargador: int, en_reserva: int) -> void:
	_municion[activa] = Vector2i(en_cargador, en_reserva)


func municion_activa() -> Vector2i:
	return _municion[activa]


func _emitir() -> void:
	cambio.emit(armas, activa)
