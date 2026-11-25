class_name JineteGrande
extends EnemigoCuerpoACuerpo
## Jinete grande: lento y resistente. A media distancia avisa (tiembla y
## destella en rojo) y embiste en línea recta. Si choca contra una pared queda
## aturdido unos segundos: la ventana para castigarlo.
##
## Cuando no embiste, se comporta como cualquier enemigo cuerpo a cuerpo.

enum Embestida { NINGUNA, AVISO, CARGA, ATURDIDO }

## Aceleración mientras avisa o carga: arranca y frena casi en seco.
const ACELERACION_EMBESTIDA := 80.0
const PARPADEO := 0.16

@onready var _material_aviso: Material = preload("res://entidades/enemigos/material_aviso.tres")

var _d: DatosEnemigoEmbestida
var _embestida := Embestida.NINGUNA
var _restante := 0.0
var _enfriamiento_carga := 0.0
var _direccion_carga := Vector3.ZERO
var _golpeo := false


func _ready() -> void:
	super._ready()
	_d = datos as DatosEnemigoEmbestida
	_enfriamiento_carga = _d.enfriamiento_embestida * 0.5


func _decidir(delta: float) -> Vector3:
	_enfriamiento_carga -= delta
	match _embestida:
		Embestida.NINGUNA:
			if _objetivo and _estado == Estado.PERSEGUIR and _enfriamiento_carga <= 0.0 and _puede_embestir():
				_embestida = Embestida.AVISO
				_restante = _d.aviso_embestida
				return Vector3.ZERO
			return super._decidir(delta)
		Embestida.AVISO:
			_restante -= delta
			if _objetivo:
				_girar_hacia(_objetivo.global_position, delta)
			if _restante <= 0.0:
				_embestida = Embestida.CARGA
				_restante = _d.duracion_embestida
				_direccion_carga = -global_basis.z
				_direccion_carga.y = 0.0
				_direccion_carga = _direccion_carga.normalized()
				_golpeo = false
			return Vector3.ZERO
		Embestida.CARGA:
			_restante -= delta
			if not _golpeo and _objetivo and _distancia_al_objetivo() < _d.radio_golpe_embestida:
				_golpeo = true
				if _objetivo.has_method("recibir_dano"):
					_objetivo.recibir_dano(_d.dano_embestida)
			# Tras el primer instante, chocar con una pared lo aturde.
			if is_on_wall() and _restante < _d.duracion_embestida - 0.15:
				_embestida = Embestida.ATURDIDO
				_restante = _d.aturdimiento
				return Vector3.ZERO
			if _restante <= 0.0:
				_terminar_embestida()
			return _direccion_carga * _d.velocidad_embestida
		Embestida.ATURDIDO:
			_restante -= delta
			if _restante <= 0.0:
				_terminar_embestida()
			return Vector3.ZERO
	return Vector3.ZERO


func _aceleracion_actual() -> float:
	return datos.aceleracion if _embestida == Embestida.NINGUNA else ACELERACION_EMBESTIDA


func _puede_embestir() -> bool:
	var distancia := _distancia_al_objetivo()
	return distancia >= _d.distancia_minima_embestida and distancia <= _d.distancia_maxima_embestida \
		and _hay_vision(_punto_ojos(), _pecho_objetivo())


func _terminar_embestida() -> void:
	_embestida = Embestida.NINGUNA
	_enfriamiento_carga = _d.enfriamiento_embestida


func _animar(delta: float) -> void:
	var avisando := _embestida == Embestida.AVISO
	# Temblor y destello rojo intermitente durante el aviso.
	_modelo.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.06 if avisando else 0.0
	if avisando:
		var encendido := fmod(_restante, PARPADEO) < PARPADEO / 2.0
		for malla in _mallas:
			malla.material_overlay = _material_aviso if encendido else null
	elif _destello_restante <= 0.0:
		for malla in _mallas:
			malla.material_overlay = null
	# Aturdido, se ladea; si no, la inclinación normal del ataque.
	if _embestida == Embestida.ATURDIDO:
		_modelo.rotation.z = lerpf(_modelo.rotation.z, deg_to_rad(18.0), 1.0 - exp(-8.0 * delta))
	else:
		_modelo.rotation.z = lerpf(_modelo.rotation.z, 0.0, 1.0 - exp(-8.0 * delta))
		super._animar(delta)
	# Al ladearse, las patas de un lado bajarían bajo el suelo: se levanta el
	# cuerpo lo que baja ese lado (medio ancho entre patas, un metro).
	_modelo.position.y = absf(sin(_modelo.rotation.z)) * 1.05
