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
var _recarga_total := 1.0
var _manos := {}
var _mano_izquierda: MeshInstance3D
var _mano_derecha: MeshInstance3D
var _repuesto: MeshInstance3D
var _cargador: MeshInstance3D
var _movil: MeshInstance3D
var _tipo := ""
## Bombeo o cerrojo tras cada disparo (escopeta y francotirador, con manos).
var _accion_restante := 0.0
var _accion_total := 1.0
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
	_accion_restante = maxf(_accion_restante - delta, 0.0)

	if _recargando:
		_recarga_restante -= delta
		if _recarga_restante <= 0.0:
			_terminar_recarga()

	_destello_restante -= delta
	_destello.visible = _destello_restante > 0.0
	_animar_modelo(delta)
	_animar_manos()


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
	_recarga_total = maxf(_recarga_restante, 0.01)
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
	if _movil and en_cargador > 0:
		_accion_total = _espera
		_accion_restante = _espera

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
		_manos = ModeloArma.manos(datos)
		_mano_derecha = _malla_hija(_modelo, "Manos")
		_mano_derecha.mesh = _manos["derecha"]
		_mano_derecha.position = _cuerpo.position
		_mano_izquierda = _malla_hija(_modelo, "ManoIzquierda")
		_mano_izquierda.mesh = _manos["izquierda"]
		_repuesto = _malla_hija(_mano_izquierda, "Repuesto")
		_repuesto.mesh = _manos["repuesto"]
		# Con manos, el cargador y la corredera o el cerrojo van aparte para moverlos.
		_cuerpo.mesh = resultado[2]
		_cargador = _malla_hija(_modelo, "Cargador")
		_cargador.mesh = resultado[3]
		_movil = _malla_hija(_modelo, "Movil")
		_movil.mesh = resultado[4]
		_movil.position = _cuerpo.position
		_movil.rotation = Vector3.ZERO
		if resultado[4] == null:
			_movil = null
		_tipo = datos.tipo.resource_path.get_file().get_basename() if datos.tipo else ""
		_accion_restante = 0.0
	_boca.position.z = FONDO_MODELO - largo - 0.01


func _malla_hija(padre: Node3D, nombre: String) -> MeshInstance3D:
	var malla := padre.get_node_or_null(nombre) as MeshInstance3D
	if malla == null:
		malla = MeshInstance3D.new()
		malla.name = nombre
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(malla)
	return malla


## El modelo vuelve a su sitio tras el culatazo. Al recargar, con manos, se
## ladea para mostrar la boca del cargador; sin manos, solo baja el cañón.
func _animar_modelo(delta: float) -> void:
	var suavizado := 1.0 - exp(-14.0 * delta)
	var inclinacion := 0.0
	var ladeo := 0.0
	var reposo := _posicion_reposo
	if _recargando:
		inclinacion = deg_to_rad(4.0 if con_manos else -35.0)
		if con_manos:
			ladeo = deg_to_rad(35.0)
			reposo += _manos.get("elevacion", Vector3.ZERO)
	_modelo.position = _modelo.position.lerp(reposo, suavizado)
	_modelo.rotation.x = lerpf(_modelo.rotation.x, inclinacion, suavizado)
	_modelo.rotation.z = lerpf(_modelo.rotation.z, ladeo, suavizado)


## Mano izquierda durante la recarga, por tramos según el avance (0 a 1):
## saca el cargador y lo baja fuera de la vista, vuelve con uno nuevo, lo mete
## con un golpe y regresa al guardamanos. La escopeta, en cambio, mete tres
## cartuchos uno tras otro. Fuera de la recarga, la escopeta bombea y el
## francotirador acciona el cerrojo después de cada disparo.
func _animar_manos() -> void:
	if _mano_izquierda == null:
		return
	var fondo := Vector3(0.0, 0.0, FONDO_MODELO)
	var pozo: Vector3 = _manos["pozo"] + fondo
	var apoyo: Variant = _manos["apoyo"]
	var abajo := pozo + Vector3(-0.1, -0.34, 0.12)
	var debajo := pozo + Vector3(0.0, -0.06, 0.0)
	var reposo: Vector3 = (apoyo as Vector3) + fondo if apoyo != null else abajo
	_cargador.position = fondo
	_cargador.visible = true
	_mano_derecha.position = fondo
	_repuesto.visible = false
	if not _recargando:
		_mano_izquierda.visible = apoyo != null
		_mano_izquierda.position = reposo
		_animar_accion(fondo)
		return
	_mano_izquierda.visible = true
	if _movil:
		_movil.position = fondo
		_movil.rotation = Vector3.ZERO
	var p := clampf(1.0 - _recarga_restante / _recarga_total, 0.0, 1.0)
	if _manos["cartuchos"]:
		var ventana := pozo + Vector3(-0.025, -0.03, 0.0)
		var cerca := ventana + Vector3(-0.05, -0.12, 0.06)
		if p < 0.1 or p > 0.9:
			_mano_izquierda.position = _entre([[0.0, reposo], [0.1, cerca], [0.9, cerca], [1.0, reposo]], p)
			return
		# Tres idas y vueltas a la ventana de carga
		var q := fmod((p - 0.1) / 0.8 * 3.0, 1.0)
		_mano_izquierda.position = _entre([[0.0, cerca], [0.55, ventana], [1.0, cerca]], q)
		_repuesto.visible = q < 0.55
		_repuesto.position = Vector3(0, 0.03, -0.01)
		return
	_mano_izquierda.position = _entre([[0.0, reposo], [0.15, debajo], [0.4, abajo], [0.7, debajo],
		[0.76, debajo + Vector3(0, 0.015, 0)], [0.84, debajo], [1.0, reposo]], p)
	# El cargador sale con la mano y entra con ella.
	if p >= 0.15 and p < 0.7:
		_cargador.position = fondo + _mano_izquierda.position - debajo


## Bombeo de la escopeta (corredera y mano hacia atrás y adelante) y cerrojo
## del francotirador: la mano derecha suelta la empuñadura, toma el pomo,
## sube la palanca, la lleva atrás, la devuelve, la baja y vuelve.
func _animar_accion(fondo: Vector3) -> void:
	if _movil == null:
		return
	var q := 1.0 - _accion_restante / _accion_total if _accion_restante > 0.0 else 1.0
	_movil.position = fondo
	_movil.rotation = Vector3.ZERO
	if _tipo == "escopeta":
		var atras := Vector3(0, 0, 0.09 * sin(PI * smoothstep(0.1, 0.7, q)))
		_movil.position += atras
		_mano_izquierda.position += atras
	elif _tipo == "francotirador":
		var giro := deg_to_rad(65.0) * (smoothstep(0.15, 0.3, q) - smoothstep(0.68, 0.8, q))
		var atras := 0.07 * (smoothstep(0.3, 0.45, q) - smoothstep(0.53, 0.68, q))
		_movil.rotation.z = giro
		_movil.position.z += atras
		# Dónde queda el pomo: la palanca gira alrededor del eje del cañón.
		var pomo: Vector3 = _manos["pomo"]
		var pomo_ahora := Vector3(pomo.x * cos(giro) - pomo.y * sin(giro), pomo.x * sin(giro) + pomo.y * cos(giro), pomo.z + atras)
		# Los dedos rodean la empuñadura por la derecha; el desfase los pone
		# sobre el pomo.
		var hasta_pomo: Vector3 = pomo_ahora - _manos["agarre"] + Vector3(-0.03, -0.025, 0.0)
		var tomado := smoothstep(0.0, 0.14, q) - smoothstep(0.82, 1.0, q)
		_mano_derecha.position = fondo + hasta_pomo * tomado


## Interpolación suave entre claves [tiempo, posición].
static func _entre(claves: Array, t: float) -> Vector3:
	for i in claves.size() - 1:
		var a: Array = claves[i]
		var b: Array = claves[i + 1]
		if t <= b[0]:
			var u := smoothstep(0.0, 1.0, inverse_lerp(a[0], b[0], t))
			return (a[1] as Vector3).lerp(b[1], u)
	return claves[-1][1]
