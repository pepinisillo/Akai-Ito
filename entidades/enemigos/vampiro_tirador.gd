class_name VampiroTirador
extends Enemigo
## Vampiro tirador: busca una cobertura a media distancia, se agacha detrás,
## se asoma, avisa con un láser rojo y dispara una ráfaga.
##
##   REPOSICIONAR → CUBIERTO → APUNTAR → DISPARAR → CUBIERTO o REPOSICIONAR
##
## Las coberturas son nodos Marker3D del grupo «coberturas» colocados en la
## arena. Sirve una cobertura si, desde ella, una pared tapa al tirador
## agachado y lo deja ver al objetivo cuando se asoma.

enum Estado { REPOSICIONAR, CUBIERTO, APUNTAR, DISPARAR }

## Capas 1 (mundo), 2 (jugador) y 3 (compañero).
const MASCARA_BALAS := 0b111
## Altura de los ojos agachado, para comprobar que la cobertura tapa.
const ALTURA_AGACHADO := 0.9
## Cuánto baja el modelo (y sus zonas de golpe) al agacharse.
const BAJADA_AGACHADO := 0.75
## Lo mismo con el modelo de vampiro, que se agacha con su animación (debe
## coincidir con BAJADA_AGACHADO de modelos/enemigos/vampiro.gd).
const BAJADA_MODELO_AGACHADO := 0.6
## Si llegar a una cobertura tarda más, dispara desde donde esté.
const TIEMPO_MAXIMO_REPOSICION := 6.0
const PROBABILIDAD_CAMBIAR_COBERTURA := 0.35
const DISTANCIA_LLEGADA := 0.5

@export var escena_trazador: PackedScene

## Altura de reposo de cada zona de golpe, para bajarlas al agacharse.
var _alturas_zonas := {}

@onready var _aviso: MeshInstance3D = $Aviso
@onready var _boca: Node3D = $Modelo/Arma/Boca

var _d: DatosEnemigoTirador
var _estado := Estado.REPOSICIONAR
var _temporizador := 0.0
var _cobertura: Marker3D
var _balas_restantes := 0
var _sin_vision := 0.0


func _ready() -> void:
	super._ready()
	_d = datos as DatosEnemigoTirador
	_aviso.visible = false
	_cambiar_estado(Estado.REPOSICIONAR, TIEMPO_MAXIMO_REPOSICION)


func _decidir(delta: float) -> Vector3:
	_aviso.visible = false
	if not _objetivo:
		return Vector3.ZERO
	_temporizador -= delta
	var deseada := Vector3.ZERO

	match _estado:
		Estado.REPOSICIONAR:
			if _cobertura == null:
				_cobertura = _elegir_cobertura()
			if _cobertura == null or _temporizador <= 0.0:
				_cambiar_estado(Estado.APUNTAR, _d.tiempo_aviso)
			elif _distancia_a(_cobertura.global_position) < DISTANCIA_LLEGADA:
				_cambiar_estado(Estado.CUBIERTO, _d.tiempo_cubierto)
			else:
				deseada = _direccion_de_ruta(_cobertura.global_position, delta) * datos.velocidad
		Estado.CUBIERTO:
			if _temporizador <= 0.0:
				_cambiar_estado(Estado.APUNTAR, _d.tiempo_aviso)
		Estado.APUNTAR:
			_apuntar(delta)
		Estado.DISPARAR:
			if _temporizador <= 0.0:
				if _balas_restantes > 0:
					_disparar()
					_balas_restantes -= 1
					_temporizador = 1.0 / _d.disparos_por_segundo
				else:
					_despues_de_rafaga()

	_girar_hacia(_objetivo.global_position, delta)
	return deseada


func _apuntar(delta: float) -> void:
	if not _hay_vision(_punto_ojos(), _cabeza_objetivo()):
		# Sin vista, el aviso vuelve a empezar; si dura demasiado, cambia de sitio.
		_temporizador = _d.tiempo_aviso
		_sin_vision += delta
		if _sin_vision > _d.tiempo_sin_vision:
			_soltar_cobertura()
			_cambiar_estado(Estado.REPOSICIONAR, TIEMPO_MAXIMO_REPOSICION)
		return
	_sin_vision = 0.0
	_aviso.visible = true
	_estirar_entre(_aviso, _boca.global_position, _cabeza_objetivo())
	if _temporizador <= 0.0:
		_balas_restantes = _d.balas_por_rafaga
		_cambiar_estado(Estado.DISPARAR)


func _despues_de_rafaga() -> void:
	var demasiado_cerca := _distancia_al_objetivo() < _d.distancia_minima
	if _cobertura == null or demasiado_cerca or randf() < PROBABILIDAD_CAMBIAR_COBERTURA:
		_soltar_cobertura()
		_cambiar_estado(Estado.REPOSICIONAR, TIEMPO_MAXIMO_REPOSICION)
	else:
		_cambiar_estado(Estado.CUBIERTO, _d.tiempo_cubierto)


func _disparar() -> void:
	var origen := _boca.global_position
	var direccion := _con_dispersion((_pecho_objetivo() - origen).normalized(), _d.dispersion_grados)
	var fin := origen + direccion * _d.alcance_disparo
	var consulta := PhysicsRayQueryParameters3D.create(origen, fin, MASCARA_BALAS, [get_rid()])
	var resultado := get_world_3d().direct_space_state.intersect_ray(consulta)
	Sonido.reproducir_en("disparo_enemigo", origen)
	if not resultado.is_empty():
		fin = resultado.position
		if resultado.collider.has_method("recibir_dano"):
			resultado.collider.recibir_dano(datos.dano)
	if escena_trazador:
		var trazador: Node3D = escena_trazador.instantiate()
		get_tree().current_scene.add_child(trazador)
		trazador.colocar(origen, fin)


## La cobertura más cercana que cumple: distancia al objetivo dentro de la
## banda, tapa agachado, deja ver asomado y no está ocupada por otro tirador.
func _elegir_cobertura() -> Marker3D:
	var mejor: Marker3D = null
	var mejor_distancia := INF
	for marcador: Marker3D in get_tree().get_nodes_in_group("coberturas"):
		if _ocupada_por_otro(marcador):
			continue
		var punto := marcador.global_position
		var distancia_objetivo := Vector2(punto.x - _objetivo.global_position.x,
			punto.z - _objetivo.global_position.z).length()
		if distancia_objetivo < _d.distancia_minima or distancia_objetivo > _d.distancia_maxima:
			continue
		if _hay_vision(punto + Vector3(0.0, ALTURA_AGACHADO, 0.0), _pecho_objetivo()):
			continue
		if not _hay_vision(punto + Vector3(0.0, datos.altura_ojos, 0.0), _cabeza_objetivo()):
			continue
		var distancia := _distancia_a(punto)
		if distancia < mejor_distancia:
			mejor = marcador
			mejor_distancia = distancia
	if mejor:
		mejor.set_meta("ocupante", self)
	return mejor


func _soltar_cobertura() -> void:
	if _cobertura and _cobertura.has_meta("ocupante") and _cobertura.get_meta("ocupante") == self:
		_cobertura.remove_meta("ocupante")
	_cobertura = null


## El ocupante se guarda como metadato del marcador. Si ese tirador ya no existe,
## la cobertura cuenta como libre.
func _ocupada_por_otro(marcador: Marker3D) -> bool:
	if not marcador.has_meta("ocupante"):
		return false
	var ocupante: Object = marcador.get_meta("ocupante")
	return is_instance_valid(ocupante) and ocupante != self


func _antes_de_morir() -> void:
	_aviso.visible = false
	_soltar_cobertura()


func _cambiar_estado(nuevo: Estado, duracion := 0.0) -> void:
	_estado = nuevo
	_temporizador = duracion


## Agachado tras la cobertura. Con un modelo que tiene la animación
## «agachado», el modelo se agacha solo y bajan únicamente las zonas de golpe;
## si no (formas provisionales), baja el modelo entero con sus zonas.
func _animar(delta: float) -> void:
	var cubierto := _estado == Estado.CUBIERTO
	var suavizado := 1.0 - exp(-10.0 * delta)
	if _animador and _animador.has_animation("agachado"):
		for zona: Node3D in [$Modelo/ZonaCuerpo, $Modelo/ZonaCabeza]:
			if not _alturas_zonas.has(zona):
				_alturas_zonas[zona] = zona.position.y
			var altura: float = _alturas_zonas[zona] - (BAJADA_MODELO_AGACHADO if cubierto else 0.0)
			zona.position.y = lerpf(zona.position.y, altura, suavizado)
		return
	var altura := -BAJADA_AGACHADO if cubierto else 0.0
	_modelo.position.y = lerpf(_modelo.position.y, altura, suavizado)


func _animaciones_modelo() -> Array[String]:
	if _estado == Estado.CUBIERTO:
		return ["agachado", "reposo"]
	return super()


static func _con_dispersion(direccion: Vector3, grados: float) -> Vector3:
	var lateral := direccion.cross(Vector3.UP).normalized()
	var arriba := lateral.cross(direccion).normalized()
	var radio := tan(deg_to_rad(grados)) * sqrt(randf())
	var giro := randf() * TAU
	return (direccion + lateral * cos(giro) * radio + arriba * sin(giro) * radio).normalized()


## Coloca una malla de largo 1 en Z para que vaya de «desde» a «hasta».
static func _estirar_entre(malla: Node3D, desde: Vector3, hasta: Vector3) -> void:
	malla.global_position = (desde + hasta) / 2.0
	malla.look_at(hasta, Vector3.UP)
	malla.scale = Vector3(1.0, 1.0, desde.distance_to(hasta))
