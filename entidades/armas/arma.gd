class_name Arma
extends Node3D
## Arma de fuego controlada desde fuera: el jugador (o la IA del compañero)
## llama a apretar_gatillo() y recargar(). El arma no lee el teclado.
##
## Cada bala es una consulta de rayo al espacio de física (intersect_ray) desde
## el centro de la cámara. Las consultas directas permiten lanzar varios rayos
## en el mismo cuadro, necesario para los perdigones de una escopeta, y repetir
## el rayo desde el punto de impacto para los rebotes del Talismán.

signal disparo_realizado(datos: DatosArma)
signal municion_cambiada(en_cargador: int, en_reserva: int)
signal recarga_iniciada(duracion: float)
signal recarga_terminada

## Capa 1 (mundo) y capa 5 (golpes). Las balas ignoran los cuerpos de movimiento.
const MASCARA_BALAS := 0b10001
const DURACION_DESTELLO := 0.05
## Dispersión al apuntar, como fracción de la normal.
const DISPERSION_APUNTANDO := 0.5
## Extremo trasero del modelo respecto al nodo Arma, en metros.
const FONDO_MODELO := 0.15
## Segundos sin poder disparar tras cambiar de arma; el modelo sube desde abajo.
const TIEMPO_CAMBIO := 0.25
const BAJADA_CAMBIO := 0.25

@export var datos: DatosArma
## Muestra manos con guante sosteniendo el arma (solo el arma del jugador).
@export var con_manos := false
@export var escena_impacto: PackedScene

## Cuerpos que las balas atraviesan, como el propio tirador.
var excluir: Array[RID] = []
## Quien dispara: recibe la curación del efecto Sangre si tiene curar().
var tirador: Node
## Nodo desde el que salen las balas, hacia su -Z. Sin asignar: la cámara activa.
var mira: Node3D
var apuntando := false
## Lo fija el tirador (por ejemplo, el modo demonio). Multiplica el daño de cada bala.
var multiplicador_dano := 1.0
## Lo fija el tirador (mejoras). Multiplica el tiempo de recarga.
var multiplicador_recarga := 1.0
var en_cargador: int
var en_reserva: int

@onready var _modelo: Node3D = $Modelo
@onready var _cuerpo: MeshInstance3D = $Modelo/Cuerpo
@onready var _franja: MeshInstance3D = $Modelo/Franja
@onready var _boca: Node3D = $Modelo/Boca
@onready var _destello: Node3D = $Modelo/Boca/Destello

var _espera := 0.0
var _recargando := false
var _recarga_restante := 0.0
var _destello_restante := 0.0
var _posicion_reposo: Vector3


func _ready() -> void:
	_posicion_reposo = _modelo.position
	_destello.visible = false
	equipar(datos)
	_espera = 0.0
	_modelo.position = _posicion_reposo


func _physics_process(delta: float) -> void:
	_espera = maxf(_espera - delta, 0.0)

	if _recargando:
		_recarga_restante -= delta
		if _recarga_restante <= 0.0:
			_terminar_recarga()

	_destello_restante -= delta
	_destello.visible = _destello_restante > 0.0
	_animar_modelo(delta)


## Cambia el arma activa. Sin munición indicada (-1), cargador y reserva quedan llenos.
## Una recarga en curso se cancela.
func equipar(nuevos: DatosArma, cargador := -1, reserva := -1) -> void:
	datos = nuevos
	en_cargador = cargador if cargador >= 0 else datos.cargador
	en_reserva = reserva if reserva >= 0 else datos.reserva_maxima
	_espera = TIEMPO_CAMBIO
	if _recargando:
		_recargando = false
		recarga_terminada.emit()
	_actualizar_modelo()
	_modelo.position.y = _posicion_reposo.y - BAJADA_CAMBIO
	municion_cambiada.emit(en_cargador, en_reserva)


## Se llama en cada cuadro en que el gatillo está presionado.
func apretar_gatillo(recien_presionado: bool) -> void:
	if not datos.automatica and not recien_presionado:
		return
	if _recargando or _espera > 0.0:
		return
	if en_cargador > 0:
		_disparar()
	else:
		recargar()


func recargar() -> void:
	if _recargando or en_cargador >= datos.cargador or en_reserva <= 0:
		return
	_recargando = true
	_recarga_restante = datos.tiempo_recarga * multiplicador_recarga
	if tirador and tirador.is_in_group("jugador"):
		Sonido.reproducir("recarga")
	recarga_iniciada.emit(datos.tiempo_recarga)


func esta_recargando() -> bool:
	return _recargando


func reserva_llena() -> bool:
	return en_reserva >= datos.reserva_maxima


## Repone una fracción de la reserva máxima (recogible de munición).
func agregar_reserva(fraccion: float) -> void:
	en_reserva = mini(en_reserva + ceili(datos.reserva_maxima * fraccion), datos.reserva_maxima)
	municion_cambiada.emit(en_cargador, en_reserva)


func _disparar() -> void:
	en_cargador -= 1
	_espera = 1.0 / datos.disparos_por_segundo

	var origen: Node3D = mira if mira else get_viewport().get_camera_3d()
	var espacio := get_world_3d().direct_space_state
	var dispersion := datos.dispersion_grados * (DISPERSION_APUNTANDO if apuntando else 1.0)
	for i in datos.perdigones:
		var direccion := _direccion_con_dispersion(origen.global_basis, dispersion)
		_lanzar_bala(espacio, origen.global_position, direccion)

	_destello_restante = DURACION_DESTELLO
	_destello.rotation.z = randf() * TAU
	_modelo.position.z += 0.06
	_modelo.rotation.x += deg_to_rad(6.0)

	if tirador and tirador.is_in_group("jugador"):
		Sonido.reproducir("disparo")
	else:
		Sonido.reproducir_en("disparo", _boca.global_position, -4.0)
	disparo_realizado.emit(datos)
	municion_cambiada.emit(en_cargador, en_reserva)
	if en_cargador == 0:
		recargar()


## Desvía la dirección de la cámara un ángulo al azar dentro del cono de dispersión.
func _direccion_con_dispersion(base: Basis, grados: float) -> Vector3:
	var adelante := -base.z
	var radio := tan(deg_to_rad(grados)) * sqrt(randf())
	var giro := randf() * TAU
	return (adelante + base.x * cos(giro) * radio + base.y * sin(giro) * radio).normalized()


## Una bala: rayo hasta el primer impacto. Con Talismán, rebota en las superficies.
func _lanzar_bala(espacio: PhysicsDirectSpaceState3D, origen: Vector3, direccion: Vector3) -> void:
	var rebotes := int(datos.efecto.potencia) if datos.tiene_efecto(DatosEfecto.Tipo.TALISMAN) else 0
	var restante := datos.alcance
	while restante > 0.0:
		var consulta := PhysicsRayQueryParameters3D.create(
			origen, origen + direccion * restante, MASCARA_BALAS, excluir)
		consulta.collide_with_areas = true
		var resultado := espacio.intersect_ray(consulta)
		if resultado.is_empty():
			return

		var golpeado: Object = resultado.collider
		if golpeado.has_method("recibir_bala"):
			var infligido: float = golpeado.recibir_bala(
				datos.dano * multiplicador_dano, resultado.position, direccion, datos.efecto)
			_aplicar_sangre(infligido)
			return

		_dejar_marca(resultado)
		if rebotes == 0:
			return
		rebotes -= 1
		restante -= origen.distance_to(resultado.position)
		direccion = direccion.bounce(resultado.normal)
		origen = resultado.position + resultado.normal * 0.02


func _aplicar_sangre(infligido: float) -> void:
	if datos.tiene_efecto(DatosEfecto.Tipo.SANGRE) and tirador and tirador.has_method("curar"):
		tirador.curar(infligido * datos.efecto.potencia)


func _dejar_marca(resultado: Dictionary) -> void:
	if escena_impacto:
		var marca: Node3D = escena_impacto.instantiate()
		get_tree().current_scene.add_child(marca)
		marca.global_position = resultado.position + resultado.normal * 0.01


func _terminar_recarga() -> void:
	var tomadas := mini(datos.cargador - en_cargador, en_reserva)
	en_cargador += tomadas
	en_reserva -= tomadas
	_recargando = false
	recarga_terminada.emit()
	municion_cambiada.emit(en_cargador, en_reserva)


## Modelo generado con sus partes (ver ModeloArma). La parte trasera queda en
## FONDO_MODELO y la boca, delante del cañón.
func _actualizar_modelo() -> void:
	var resultado := ModeloArma.construir(datos)
	var largo: float = resultado[1]
	_cuerpo.mesh = resultado[0]
	_cuerpo.position = Vector3(0.0, 0.0, FONDO_MODELO)
	_cuerpo.rotation = Vector3.ZERO
	_franja.visible = false
	($Modelo/Empunadura as Node3D).visible = false
	if con_manos:
		var manos := _modelo.get_node_or_null("Manos") as MeshInstance3D
		if manos == null:
			manos = MeshInstance3D.new()
			manos.name = "Manos"
			manos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_modelo.add_child(manos)
		manos.mesh = ModeloArma.manos(datos)
		manos.position = _cuerpo.position
	_boca.position.z = FONDO_MODELO - largo - 0.01


## El modelo vuelve a su sitio tras el culatazo y baja durante la recarga.
func _animar_modelo(delta: float) -> void:
	var suavizado := 1.0 - exp(-14.0 * delta)
	var inclinacion := deg_to_rad(-35.0) if _recargando else 0.0
	_modelo.position = _modelo.position.lerp(_posicion_reposo, suavizado)
	_modelo.rotation.x = lerpf(_modelo.rotation.x, inclinacion, suavizado)
