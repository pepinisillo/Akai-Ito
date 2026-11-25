class_name EnemigoCuerpoACuerpo
extends Enemigo
## Enemigo que persigue y golpea de cerca con un aviso previo.
##
##   PERSEGUIR → (en alcance) PREPARAR → golpe → ENFRIAR → PERSEGUIR
##
## Durante PREPARAR el cuerpo se echa hacia atrás: es la ventana para esquivar.

enum Estado { PERSEGUIR, PREPARAR, ENFRIAR }

## El golpe acierta si el objetivo sigue dentro del alcance por este margen.
const MARGEN_ALCANCE_GOLPE := 1.15

var _estado := Estado.PERSEGUIR
var _temporizador := 0.0


func _decidir(delta: float) -> Vector3:
	if not _objetivo:
		return Vector3.ZERO
	var deseada := Vector3.ZERO

	match _estado:
		Estado.PERSEGUIR:
			if _distancia_al_objetivo() <= datos.alcance_ataque:
				_cambiar_estado(Estado.PREPARAR, datos.preparacion_ataque)
			else:
				deseada = _direccion_de_ruta(_punto_de_persecucion(), delta) * datos.velocidad
		Estado.PREPARAR:
			_temporizador -= delta
			if _temporizador <= 0.0:
				_golpear()
				_cambiar_estado(Estado.ENFRIAR, datos.enfriamiento_ataque)
		Estado.ENFRIAR:
			_temporizador -= delta
			if _temporizador <= 0.0:
				_cambiar_estado(Estado.PERSEGUIR)

	_girar_hacia(_objetivo.global_position, delta)
	return deseada


## Punto al que se dirige mientras persigue. Por defecto, el propio objetivo.
func _punto_de_persecucion() -> Vector3:
	return _objetivo.global_position


func _golpear() -> void:
	if _distancia_al_objetivo() <= datos.alcance_ataque * MARGEN_ALCANCE_GOLPE:
		if _objetivo.has_method("recibir_dano"):
			_objetivo.recibir_dano(datos.dano)


func _cambiar_estado(nuevo: Estado, duracion := 0.0) -> void:
	_estado = nuevo
	_temporizador = duracion


func _animar(delta: float) -> void:
	var inclinacion := deg_to_rad(-20.0) if _estado == Estado.PREPARAR else 0.0
	_modelo.rotation.x = lerpf(_modelo.rotation.x, inclinacion, 1.0 - exp(-12.0 * delta))
