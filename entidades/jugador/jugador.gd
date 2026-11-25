class_name Jugador
extends CharacterBody3D
## Jugador en primera persona: caminar, correr, saltar, agacharse y mirar con el mouse.
##
## El cuerpo gira en horizontal (izquierda y derecha) y el nodo Cabeza gira en
## vertical (arriba y abajo). Separar los dos giros evita que la cámara se ladee.

@export var datos: DatosMovimiento

@onready var _cabeza: Node3D = $Cabeza
@onready var _camara: CamaraJugador = $Cabeza/Camara
@onready var _arma: Arma = $Cabeza/Camara/Arma
@onready var _hud: Hud = $Hud
@onready var _salud: Salud = $Salud
@onready var _colision: CollisionShape3D = $Colision
@onready var _detector_techo: ShapeCast3D = $DetectorTecho

var _gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _agachado := false
var _altura_actual: float
## Evita que el clic que vuelve a capturar el mouse dispare el arma.
var _esperar_soltar_gatillo := false


func _ready() -> void:
	_altura_actual = datos.altura_de_pie
	_aplicar_altura()
	_conectar_arma()
	_salud.cambio.connect(_hud.mostrar_vida)
	_salud.dano_recibido.connect(_hud.mostrar_dano)
	_salud.murio.connect(_al_ser_derribado)
	_hud.mostrar_vida(_salud.actual, _salud.vida_maxima)
	_capturar_mouse(true)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_capturar_mouse(false)
	elif evento is InputEventMouseButton and evento.pressed and not _mouse_capturado():
		_capturar_mouse(true)
		_esperar_soltar_gatillo = true
	elif evento is InputEventMouseMotion and _mouse_capturado():
		_girar_camara(evento.relative)


## Punto de entrada del daño de enemigos cuerpo a cuerpo.
func recibir_dano(cantidad: float) -> void:
	_salud.recibir_dano(cantidad)


## Provisional hasta el paso 8 (derribo y compañero): la arena se reinicia.
func _al_ser_derribado() -> void:
	_hud.mostrar_derribado()
	set_physics_process(false)
	await get_tree().create_timer(2.0).timeout
	get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravedad * delta

	_actualizar_agachado(delta)

	if Input.is_action_just_pressed("saltar") and is_on_floor() and not _agachado:
		velocity.y = datos.velocidad_salto

	_mover_en_horizontal(delta)
	move_and_slide()
	_controlar_arma()


func _conectar_arma() -> void:
	_arma.excluir = [get_rid()]
	_arma.disparo_realizado.connect(_camara.aplicar_disparo)
	_arma.municion_cambiada.connect(_hud.mostrar_municion)
	_arma.recarga_iniciada.connect(_hud.mostrar_recarga)
	_arma.recarga_terminada.connect(_hud.ocultar_recarga)
	_hud.mostrar_municion(_arma.en_cargador, _arma.en_reserva)


func _controlar_arma() -> void:
	if not Input.is_action_pressed("disparar"):
		_esperar_soltar_gatillo = false
	elif not _esperar_soltar_gatillo:
		_arma.apretar_gatillo(Input.is_action_just_pressed("disparar"))

	if Input.is_action_just_pressed("recargar"):
		_arma.recargar()


func _girar_camara(desplazamiento: Vector2) -> void:
	rotate_y(-desplazamiento.x * datos.sensibilidad_mouse)
	_cabeza.rotate_x(-desplazamiento.y * datos.sensibilidad_mouse)
	var limite := deg_to_rad(datos.angulo_vertical_max)
	_cabeza.rotation.x = clampf(_cabeza.rotation.x, -limite, limite)


func _mover_en_horizontal(delta: float) -> void:
	var entrada := Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	# La entrada es local al jugador; basis la convierte a la dirección del mundo.
	var direccion := (transform.basis * Vector3(entrada.x, 0.0, entrada.y)).normalized()
	var objetivo := Vector2(direccion.x, direccion.z) * _velocidad_deseada()
	var aceleracion := datos.aceleracion_suelo if is_on_floor() else datos.aceleracion_aire

	var horizontal := Vector2(velocity.x, velocity.z).move_toward(objetivo, aceleracion * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y


func _velocidad_deseada() -> float:
	if _agachado:
		return datos.velocidad_agachado
	if Input.is_action_pressed("correr"):
		return datos.velocidad_correr
	return datos.velocidad_caminar


func _actualizar_agachado(delta: float) -> void:
	if Input.is_action_pressed("agacharse"):
		_agachado = true
	elif _agachado and not _detector_techo.is_colliding():
		# Solo se levanta si no hay techo encima.
		_agachado = false

	var altura_objetivo := datos.altura_agachado if _agachado else datos.altura_de_pie
	_altura_actual = lerpf(_altura_actual, altura_objetivo, datos.rapidez_agacharse * delta)
	_aplicar_altura()


func _aplicar_altura() -> void:
	var capsula := _colision.shape as CapsuleShape3D
	capsula.height = _altura_actual
	_colision.position.y = _altura_actual / 2.0
	_cabeza.position.y = _altura_actual - datos.margen_cabeza


func _capturar_mouse(capturar: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capturar else Input.MOUSE_MODE_VISIBLE


func _mouse_capturado() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
