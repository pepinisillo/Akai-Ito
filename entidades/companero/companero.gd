class_name Companero
extends CharacterBody3D
## Compañero controlado por la IA. Sigue al jugador, dispara al enemigo más
## cercano que ve y lo levanta cuando cae. Nunca muere: sin vida se arrodilla
## hasta que el jugador lo levanta.
##
##   SEGUIR (disparando si ve enemigos) → (jugador derribado) AYUDAR → SEGUIR
##   cualquier estado → (sin vida) DERRIBADO → (el jugador lo levanta) SEGUIR
##
## Usa la misma escena Arma que el jugador: la IA llama a apretar_gatillo()
## y las balas salen del nodo Mira, que apunta al enemigo.

enum Estado { SEGUIR, AYUDAR, DERRIBADO }

const MASCARA_VISION := 0b1
const INTERVALO_RUTA := 0.2
const INTERVALO_OBJETIVO := 0.4
const ALTURA_OJOS := 1.55
const ALTURA_PECHO_ENEMIGO := 1.0
const BAJADA_ARRODILLADO := 0.55
const DISTANCIA_AYUDAR := 1.6
const CARPETA_MODELOS := "res://modelos/locales/"
## Velocidad horizontal a partir de la cual se considera que camina.
const VELOCIDAD_CAMINAR := 0.5
const MEZCLA_ANIMACION := 0.2

@export var datos: DatosCompanero
## Datos que se usan si el jugador eligió al mismo personaje que «datos»
## (jugando con Mika, el compañero es Yuu).
@export var datos_alternativos: DatosCompanero

@onready var _salud: Salud = $Salud
@onready var _navegador: NavigationAgent3D = $Navegador
@onready var _modelo: Node3D = $Modelo
@onready var _mira: Node3D = $Modelo/Mira
@onready var _arma: Arma = $Modelo/Mira/Arma
@onready var _indicacion: Label3D = $Indicacion

var estado := Estado.SEGUIR
var _gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _jugador: Node3D
var _enemigo: Node3D
var _tiempo_en_objetivo := 0.0
var _temporizador_ruta := 0.0
var _temporizador_objetivo := 0.0
var _progreso_ayuda := 0.0
## AnimationPlayer del modelo externo, si lo hay.
var _animador: AnimationPlayer


func _ready() -> void:
	if datos_alternativos and Partida.personaje == datos.id:
		datos = datos_alternativos
	_aplicar_aspecto()
	_cargar_modelo()
	_salud.configurar(datos.vida)
	_salud.cambio.connect(func(_a: float, _m: float) -> void: _emitir_vida())
	_salud.murio.connect(_al_quedar_sin_vida)
	_arma.mira = _mira
	_arma.excluir = [get_rid()]
	_arma.tirador = self
	_indicacion.visible = false
	($Burbuja as BurbujaMundo).id_hablante = datos.id
	Eventos.jugador_derribado.connect(_al_caer_jugador)
	_emitir_vida.call_deferred()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravedad * delta
	_jugador = get_tree().get_first_node_in_group("jugador") as Node3D

	var deseada := Vector3.ZERO
	match estado:
		Estado.SEGUIR:
			deseada = _seguir(delta)
			_combatir(delta)
		Estado.AYUDAR:
			deseada = _ayudar(delta)

	var horizontal := Vector2(velocity.x, velocity.z).move_toward(
		Vector2(deseada.x, deseada.z), datos.aceleracion * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	move_and_slide()

	# Con animación propia de derribo, el modelo no se hunde: la animación lo arrodilla.
	var hundir := estado == Estado.DERRIBADO and not _tiene_animacion("derribado")
	var altura := -BAJADA_ARRODILLADO if hundir else 0.0
	_modelo.position.y = lerpf(_modelo.position.y, altura, 1.0 - exp(-10.0 * delta))
	_animar()


## Punto de entrada del daño de los enemigos.
func recibir_dano(cantidad: float) -> void:
	if estado != Estado.DERRIBADO:
		_salud.recibir_dano(cantidad)


func curar(cantidad: float) -> void:
	_salud.curar(cantidad)


func puede_ser_objetivo() -> bool:
	return estado != Estado.DERRIBADO


func esta_derribado() -> bool:
	return estado == Estado.DERRIBADO


## Progreso (0 a 1) de levantar al jugador; lo muestra el HUD.
func progreso_ayuda() -> float:
	return _progreso_ayuda / datos.tiempo_levantar_jugador if estado == Estado.AYUDAR else 0.0


## Lo llama el jugador tras mantener «interactuar» a su lado.
func levantar() -> void:
	if estado != Estado.DERRIBADO:
		return
	_salud.revivir(datos.vida * datos.vida_al_levantar)
	estado = Estado.SEGUIR
	_indicacion.visible = false
	Eventos.companero_levantado.emit()
	_emitir_vida()


func _seguir(delta: float) -> Vector3:
	if _jugador == null:
		return Vector3.ZERO
	var punto := _jugador.global_position + _jugador.global_basis * datos.posicion_relativa
	if _distancia_a(punto) < datos.margen_seguir:
		return Vector3.ZERO
	var corre := _distancia_a(_jugador.global_position) > datos.distancia_correr
	return _direccion_de_ruta(punto, delta) * (datos.velocidad_correr if corre else datos.velocidad)


func _combatir(delta: float) -> void:
	_temporizador_objetivo -= delta
	if _temporizador_objetivo <= 0.0 or not _enemigo_valido(_enemigo):
		_temporizador_objetivo = INTERVALO_OBJETIVO
		var nuevo := _buscar_enemigo()
		if nuevo != _enemigo:
			_enemigo = nuevo
			_tiempo_en_objetivo = 0.0

	if _enemigo == null:
		_mira.rotation = Vector3.ZERO
		var avance := Vector3(velocity.x, 0.0, velocity.z)
		if avance.length() > 0.5:
			_girar_hacia(global_position + avance, delta)
		return

	var punto := _enemigo.global_position + Vector3(0.0, ALTURA_PECHO_ENEMIGO, 0.0)
	_girar_hacia(punto, delta)
	_mira.look_at(punto, Vector3.UP)
	_tiempo_en_objetivo += delta
	if _tiempo_en_objetivo >= datos.tiempo_reaccion:
		# Munición infinita: el compañero nunca se queda sin balas.
		_arma.en_reserva = _arma.datos.reserva_maxima
		_arma.apretar_gatillo(true)


func _ayudar(delta: float) -> Vector3:
	if _jugador == null or not _jugador.derribado:
		estado = Estado.SEGUIR
		_progreso_ayuda = 0.0
		return Vector3.ZERO
	_mira.rotation = Vector3.ZERO
	if _distancia_a(_jugador.global_position) > DISTANCIA_AYUDAR:
		_girar_hacia(_jugador.global_position, delta)
		return _direccion_de_ruta(_jugador.global_position, delta) * datos.velocidad_correr
	_girar_hacia(_jugador.global_position, delta)
	_progreso_ayuda += delta
	if _progreso_ayuda >= datos.tiempo_levantar_jugador:
		_progreso_ayuda = 0.0
		estado = Estado.SEGUIR
		_jugador.levantar(datos.vida_al_levantar)
	return Vector3.ZERO


func _buscar_enemigo() -> Node3D:
	var ojos := global_position + Vector3(0.0, ALTURA_OJOS, 0.0)
	var mejor: Node3D = null
	var mejor_distancia := INF
	for enemigo: Node3D in get_tree().get_nodes_in_group("enemigos"):
		if not _enemigo_valido(enemigo):
			continue
		var distancia := global_position.distance_to(enemigo.global_position)
		if distancia < mejor_distancia \
				and _hay_vision(ojos, enemigo.global_position + Vector3(0.0, ALTURA_PECHO_ENEMIGO, 0.0)):
			mejor = enemigo
			mejor_distancia = distancia
	return mejor


func _enemigo_valido(enemigo: Node3D) -> bool:
	return is_instance_valid(enemigo) and not enemigo.get("muerto") \
		and global_position.distance_to(enemigo.global_position) <= datos.alcance


func _al_caer_jugador() -> void:
	if estado != Estado.DERRIBADO:
		estado = Estado.AYUDAR
		_progreso_ayuda = 0.0


func _al_quedar_sin_vida() -> void:
	estado = Estado.DERRIBADO
	_enemigo = null
	_progreso_ayuda = 0.0
	_indicacion.visible = true
	Eventos.companero_derribado.emit()
	_emitir_vida()


func _aplicar_aspecto() -> void:
	($Nombre as Label3D).text = datos.nombre
	var abrigo := ($Modelo/Cuerpo as MeshInstance3D).mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	abrigo.albedo_color = datos.color_abrigo
	($Modelo/Cuerpo as MeshInstance3D).material_override = abrigo
	$Modelo/Ojos.visible = datos.ojos_rojos


## Cambia las formas provisionales por un modelo externo, si existe.
func _cargar_modelo() -> void:
	var escena := datos.modelo
	var ruta := CARPETA_MODELOS + datos.id + ".glb"
	if escena == null and ResourceLoader.exists(ruta):
		escena = load(ruta) as PackedScene
	if escena == null:
		return
	var instancia := escena.instantiate() as Node3D
	if instancia == null:
		push_warning("El modelo de %s no es un Node3D." % datos.id)
		return
	instancia.name = "Externo"
	_modelo.add_child(instancia)
	for forma in ["Cuerpo", "Cabeza", "Ojos"]:
		_modelo.get_node(forma).visible = false
	var animadores := instancia.find_children("*", "AnimationPlayer", true, false)
	if not animadores.is_empty():
		_animador = animadores[0] as AnimationPlayer


## Nombre de la animación que corresponde al estado y la velocidad.
## Si el modelo no tiene esa animación, se usa la siguiente de la lista.
func _animacion_deseada() -> Array[String]:
	var rapidez := Vector2(velocity.x, velocity.z).length()
	match estado:
		Estado.DERRIBADO:
			return ["derribado", "reposo"]
		Estado.AYUDAR:
			if rapidez < VELOCIDAD_CAMINAR:
				return ["ayudar", "reposo"]
	if rapidez > (datos.velocidad + datos.velocidad_correr) * 0.5:
		return ["correr", "caminar", "reposo"]
	if rapidez > VELOCIDAD_CAMINAR:
		return ["caminar", "reposo"]
	if _enemigo != null:
		return ["disparar", "reposo"]
	return ["reposo"]


func _animar() -> void:
	if _animador == null:
		return
	for nombre in _animacion_deseada():
		if _animador.has_animation(nombre):
			if _animador.current_animation != nombre:
				_animador.play(nombre, MEZCLA_ANIMACION)
			return


func _tiene_animacion(nombre: String) -> bool:
	return _animador != null and _animador.has_animation(nombre)


func _emitir_vida() -> void:
	Eventos.companero_vida.emit(datos.nombre, _salud.actual, _salud.vida_maxima, estado == Estado.DERRIBADO)


func _distancia_a(punto: Vector3) -> float:
	return Vector2(punto.x - global_position.x, punto.z - global_position.z).length()


func _direccion_de_ruta(destino: Vector3, delta: float) -> Vector3:
	_temporizador_ruta -= delta
	if _temporizador_ruta <= 0.0:
		_temporizador_ruta = INTERVALO_RUTA
		_navegador.target_position = destino
	var direccion := _navegador.get_next_path_position() - global_position
	direccion.y = 0.0
	return direccion.normalized()


func _girar_hacia(punto: Vector3, delta: float) -> void:
	var direccion := punto - global_position
	direccion.y = 0.0
	if direccion.length_squared() < 0.001:
		return
	rotation.y = rotate_toward(rotation.y, atan2(-direccion.x, -direccion.z),
		deg_to_rad(datos.velocidad_giro) * delta)


func _hay_vision(desde: Vector3, hasta: Vector3) -> bool:
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, MASCARA_VISION)
	return get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()
