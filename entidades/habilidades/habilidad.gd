class_name Habilidad
extends Node
## Base de las habilidades especiales con medidor (posesión de Yuu, sed de Mika).
##
##   LISTA → (usar) ACTIVA → ENFRIAMIENTO → LISTA
##   cualquier estado → (medidor al máximo) DESCONTROL → ENFRIAMIENTO
##
## Cada uso sube el medidor. Según los datos, el medidor baja solo tras un rato
## sin subir (posesión) o sube solo con el tiempo (sed). Con el medidor al
## máximo, el personaje pierde parte del control unos segundos.
## Cada habilidad concreta sobrescribe _al_usar() y, si mueve al personaje,
## _procesar_activa() y velocidad_forzada().

signal medidor_cambiado(valor: float, maximo: float)
signal estado_cambiado(estado: Estado)

enum Estado { LISTA, ACTIVA, ENFRIAMIENTO, DESCONTROL }

@export var datos: DatosHabilidad

## Personaje que usa la habilidad. Lo asigna el jugador.
var cuerpo: CharacterBody3D
## Multiplica lo que sube el medidor con cada uso (mejoras). Lo fija el jugador.
var multiplicador_medidor := 1.0
var medidor := 0.0
var estado := Estado.LISTA
var _restante := 0.0
var _espera_bajada := 0.0


func _physics_process(delta: float) -> void:
	if estado == Estado.ACTIVA:
		_procesar_activa(delta)
	if estado != Estado.LISTA:
		_restante -= delta
		if _restante <= 0.0:
			_avanzar_estado()

	if estado == Estado.DESCONTROL:
		return
	if datos.subida_por_segundo > 0.0:
		_cambiar_medidor(medidor + datos.subida_por_segundo * delta)
	_espera_bajada -= delta
	if _espera_bajada <= 0.0 and datos.bajada_por_segundo > 0.0 and medidor > 0.0:
		_cambiar_medidor(medidor - datos.bajada_por_segundo * delta)


func usar() -> bool:
	if estado != Estado.LISTA:
		return false
	_cambiar_estado(Estado.ACTIVA, _duracion_activa())
	_al_usar()
	Eventos.habilidad_usada.emit(datos.nombre)
	sumar_medidor(datos.medidor_por_uso * multiplicador_medidor)
	return true


func sumar_medidor(cantidad: float) -> void:
	if estado == Estado.DESCONTROL:
		return
	_espera_bajada = datos.retraso_bajada
	_cambiar_medidor(medidor + cantidad)


## Baja el medidor (viales de sangre para la sed).
func reducir_medidor(cantidad: float) -> void:
	if estado != Estado.DESCONTROL:
		_cambiar_medidor(medidor - cantidad)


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


## Velocidad que la habilidad impone al personaje (embestida). Cero: ninguna.
func velocidad_forzada() -> Vector3:
	return Vector3.ZERO


## Segundos que le quedan al estado actual (0 si está lista).
func restante() -> float:
	return maxf(_restante, 0.0) if estado != Estado.LISTA else 0.0


func _al_usar() -> void:
	pass


func _procesar_activa(_delta: float) -> void:
	pass


func _al_terminar_activa() -> void:
	pass


func _duracion_activa() -> float:
	return datos.duracion


func _cambiar_medidor(valor: float) -> void:
	medidor = clampf(valor, 0.0, datos.medidor_maximo)
	medidor_cambiado.emit(medidor, datos.medidor_maximo)
	if medidor >= datos.medidor_maximo and estado != Estado.DESCONTROL:
		if estado == Estado.ACTIVA:
			_al_terminar_activa()
		_cambiar_estado(Estado.DESCONTROL, datos.duracion_descontrol)
		Eventos.descontrol_iniciado.emit()


func _avanzar_estado() -> void:
	match estado:
		Estado.ACTIVA:
			_al_terminar_activa()
			_cambiar_estado(Estado.ENFRIAMIENTO, datos.enfriamiento)
		Estado.DESCONTROL:
			_espera_bajada = datos.retraso_bajada
			_cambiar_estado(Estado.ENFRIAMIENTO, datos.enfriamiento)
			_cambiar_medidor(datos.medidor_tras_descontrol)
			Eventos.descontrol_terminado.emit()
		Estado.ENFRIAMIENTO:
			_cambiar_estado(Estado.LISTA, 0.0)


func _cambiar_estado(nuevo: Estado, duracion: float) -> void:
	estado = nuevo
	_restante = duracion
	estado_cambiado.emit(estado)
