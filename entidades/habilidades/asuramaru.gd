class_name HabilidadAsuramaru
extends Node
## Modo demonio de Yuu y su medidor de posesión.
##
##   LISTA → (usar) ACTIVA → ENFRIAMIENTO → LISTA
##   cualquier estado → (posesión al máximo) DESCONTROL → ENFRIAMIENTO
##
## Cada uso sube la posesión, que baja sola tras un rato sin subir. Las armas
## con Hambre también la suben al recargar. Con la posesión al máximo, el
## demonio toma el control: el jugador lo dirige solo en parte.

signal medidor_cambiado(valor: float, maximo: float)
signal estado_cambiado(estado: Estado)

enum Estado { LISTA, ACTIVA, ENFRIAMIENTO, DESCONTROL }

@export var datos: DatosHabilidad

var medidor := 0.0
var estado := Estado.LISTA
var _restante := 0.0
var _espera_bajada := 0.0


func _physics_process(delta: float) -> void:
	if estado != Estado.LISTA:
		_restante -= delta
		if _restante <= 0.0:
			_avanzar_estado()

	if estado == Estado.DESCONTROL:
		return
	_espera_bajada -= delta
	if _espera_bajada <= 0.0 and medidor > 0.0:
		medidor = maxf(medidor - datos.bajada_por_segundo * delta, 0.0)
		medidor_cambiado.emit(medidor, datos.medidor_maximo)


func usar() -> bool:
	if estado != Estado.LISTA:
		return false
	_cambiar_estado(Estado.ACTIVA, datos.duracion)
	Eventos.habilidad_usada.emit(datos.nombre)
	sumar_medidor(datos.medidor_por_uso)
	return true


func sumar_medidor(cantidad: float) -> void:
	if estado == Estado.DESCONTROL:
		return
	medidor = minf(medidor + cantidad, datos.medidor_maximo)
	_espera_bajada = datos.retraso_bajada
	medidor_cambiado.emit(medidor, datos.medidor_maximo)
	if medidor >= datos.medidor_maximo:
		_cambiar_estado(Estado.DESCONTROL, datos.duracion_descontrol)
		Eventos.descontrol_iniciado.emit()


func en_descontrol() -> bool:
	return estado == Estado.DESCONTROL


func multiplicador_dano() -> float:
	match estado:
		Estado.ACTIVA: return datos.multiplicador_dano
		Estado.DESCONTROL: return datos.multiplicador_dano_descontrol
	return 1.0


func multiplicador_velocidad() -> float:
	match estado:
		Estado.ACTIVA: return datos.multiplicador_velocidad
		Estado.DESCONTROL: return datos.multiplicador_velocidad_descontrol
	return 1.0


## Segundos que le quedan al estado actual (0 si está lista).
func restante() -> float:
	return maxf(_restante, 0.0) if estado != Estado.LISTA else 0.0


func _avanzar_estado() -> void:
	match estado:
		Estado.ACTIVA:
			_cambiar_estado(Estado.ENFRIAMIENTO, datos.enfriamiento)
		Estado.DESCONTROL:
			medidor = datos.medidor_tras_descontrol
			_espera_bajada = datos.retraso_bajada
			medidor_cambiado.emit(medidor, datos.medidor_maximo)
			_cambiar_estado(Estado.ENFRIAMIENTO, datos.enfriamiento)
			Eventos.descontrol_terminado.emit()
		Estado.ENFRIAMIENTO:
			_cambiar_estado(Estado.LISTA, 0.0)


func _cambiar_estado(nuevo: Estado, duracion: float) -> void:
	estado = nuevo
	_restante = duracion
	estado_cambiado.emit(estado)
