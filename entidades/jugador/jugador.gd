class_name Jugador
extends CharacterBody3D
## Jugador en primera persona: caminar, correr, saltar, agacharse y mirar con el mouse.
##
## El cuerpo gira en horizontal (izquierda y derecha) y el nodo Cabeza gira en
## vertical (arriba y abajo). Separar los dos giros evita que la cámara se ladee.

## Con controles táctiles, arrastrar el dedo a la derecha de esta fracción del
## ancho de la pantalla gira la cámara, con este multiplicador de sensibilidad.
const INICIO_ZONA_MIRAR := 0.45
const SENSIBILIDAD_TACTIL := 1.6

## Durante el descontrol, el demonio deja de acercarse a esta distancia del enemigo.
const DISTANCIA_DEMONIO := 3.0

## Altura de la cápsula y distancia para levantar al compañero cuando está derribado.
const ALTURA_DERRIBADO := 0.7
const DISTANCIA_LEVANTAR := 2.2
## Segundos entre la derrota (los dos derribados) y el reinicio de la arena.
const ESPERA_DERROTA := 3.0

## Capa 6 (recogibles) y distancia máxima para recoger mirando un objeto.
const MASCARA_RECOGIBLES := 0b100000
const ALCANCE_RECOGER := 3.5

@export var datos: DatosMovimiento

@onready var _cabeza: Node3D = $Cabeza
@onready var _camara: CamaraJugador = $Cabeza/Camara
@onready var _arma: Arma = $Cabeza/Camara/Arma
@onready var _hud: Hud = $Hud
@onready var _salud: Salud = $Salud
@onready var _inventario: InventarioArmas = $Inventario
## Una habilidad por personaje, con el id del personaje como nombre de nodo.
@onready var _habilidad: Habilidad = $Habilidades.get_node(Partida.personaje)
@onready var _colision: CollisionShape3D = $Colision
@onready var _detector_techo: ShapeCast3D = $DetectorTecho

var _gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _agachado := false
var _altura_actual: float
## Evita que el clic que vuelve a capturar el mouse dispare el arma.
var _esperar_soltar_gatillo := false
var _botin_apuntado: BotinArma
var _maquina_apuntada: MaquinaExpendedora
## Enemigo hacia el que tira el demonio durante el descontrol.
var _objetivo_demonio: Node3D
## Sin vida: no se mueve ni dispara hasta que el compañero lo levanta.
var derribado := false
var _derrotado := false
var _progreso_levantar := 0.0
## Vida máxima sin mejoras, tomada del nodo Salud al empezar.
var _vida_base: float
var _sin_dano := 0.0
## Último cuadro de física procesado. Un salto en la cuenta indica que el juego
## estuvo detenido (conversación, tienda, pausa).
var _ultimo_cuadro := 0
var _tras_pausa := false


func _ready() -> void:
	_altura_actual = datos.altura_de_pie
	_aplicar_altura()
	_conectar_arma()
	_inventario.cambio.connect(_hud.mostrar_inventario)
	_inventario.iniciar(_arma.datos)
	_vida_base = _salud.vida_maxima
	_salud.dano_recibido.connect(func(_c: float, _crit: bool) -> void: _sin_dano = 0.0)
	_salud.cambio.connect(_hud.mostrar_vida)
	_salud.dano_recibido.connect(_hud.mostrar_dano)
	_salud.murio.connect(_al_ser_derribado)
	_hud.mostrar_vida(_salud.actual, _salud.vida_maxima)
	for habilidad in $Habilidades.get_children():
		if habilidad != _habilidad:
			habilidad.process_mode = Node.PROCESS_MODE_DISABLED
	_habilidad.cuerpo = self
	_hud.configurar_medidor(_habilidad.datos.nombre_medidor, _habilidad.datos.color_medidor)
	_habilidad.medidor_cambiado.connect(_hud.mostrar_posesion)
	_arma.recarga_iniciada.connect(_al_recargar)
	_hud.mostrar_posesion(_habilidad.medidor, _habilidad.datos.medidor_maximo)
	Partida.mejoras_cambiadas.connect(_aplicar_mejoras)
	_aplicar_mejoras()
	Eventos.companero_derribado.connect(_al_caer_companero)
	Eventos.objetivo_destruido.connect(_derrota)
	_capturar_mouse(true)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventScreenDrag and ControlesTactiles.activos():
		if evento.position.x > get_viewport().get_visible_rect().size.x * INICIO_ZONA_MIRAR:
			_girar_camara(evento.relative * SENSIBILIDAD_TACTIL)
		return
	if evento is InputEventMouseButton and evento.pressed and not _mouse_capturado() \
			and evento.button_index == MOUSE_BUTTON_LEFT:
		_capturar_mouse(true)
		_esperar_soltar_gatillo = true
	elif evento is InputEventMouseMotion and _mouse_capturado() \
			and evento.device != InputEvent.DEVICE_ID_EMULATION:
		# El mouse simulado a partir de toques se ignora: el arrastre táctil ya gira la cámara.
		_girar_camara(evento.relative)
	else:
		_leer_cambio_de_arma(evento)


## La rueda del mouse solo genera eventos sueltos, por eso el cambio de arma se
## lee aquí y no consultando Input en _physics_process.
func _leer_cambio_de_arma(evento: InputEvent) -> void:
	for i in InventarioArmas.RANURAS:
		if evento.is_action_pressed("arma_%d" % (i + 1)):
			_cambiar_a(i)
			return
	if evento.is_action_pressed("arma_siguiente"):
		_cambiar_a(_inventario.vecina(1))
	elif evento.is_action_pressed("arma_anterior"):
		_cambiar_a(_inventario.vecina(-1))


func _cambiar_a(ranura: int) -> void:
	if not _inventario.puede_seleccionar(ranura):
		return
	_inventario.guardar_municion(_arma.en_cargador, _arma.en_reserva)
	_inventario.seleccionar(ranura)
	var municion := _inventario.municion_activa()
	_arma.equipar(_inventario.arma_activa(), municion.x, municion.y)
	_actualizar_tarjeta()


## Punto de entrada del daño de los enemigos.
func recibir_dano(cantidad: float) -> void:
	if not derribado:
		_salud.recibir_dano(cantidad)


## Los enemigos ignoran a los aliados derribados.
func puede_ser_objetivo() -> bool:
	return not derribado


## Punto de entrada de la curación (efecto Sangre, viales).
func curar(cantidad: float) -> void:
	_salud.curar(cantidad)


## Lo llama el compañero al terminar de levantarlo.
func levantar(fraccion_vida: float) -> void:
	if not derribado:
		return
	derribado = false
	_salud.revivir(_salud.vida_maxima * fraccion_vida)
	_hud.mostrar_derribado(false)
	Eventos.jugador_levantado.emit()


func _al_ser_derribado() -> void:
	derribado = true
	_arma.apuntando = false
	_camara.zoom_objetivo = 1.0
	_hud.mostrar_derribado(true)
	Eventos.jugador_derribado.emit()
	var companero := _companero()
	if companero == null or companero.esta_derribado():
		_derrota()


func _al_caer_companero() -> void:
	if derribado:
		_derrota()


## Los dos derribados: la arena se reinicia.
func _derrota() -> void:
	if _derrotado:
		return
	_derrotado = true
	_hud.mostrar_derrota()
	await get_tree().create_timer(ESPERA_DERROTA).timeout
	get_tree().reload_current_scene()


func _companero() -> Node3D:
	return get_tree().get_first_node_in_group("companero") as Node3D


## Mantener «interactuar» junto al compañero derribado lo levanta.
## Devuelve true mientras el jugador está junto a él (la tecla no recoge botín).
func _revisar_levantar_companero(delta: float) -> bool:
	var companero := _companero()
	if companero == null or not companero.esta_derribado() \
			or global_position.distance_to(companero.global_position) > DISTANCIA_LEVANTAR:
		_progreso_levantar = 0.0
		_hud.ocultar_accion()
		return false
	if Input.is_action_pressed("interactuar"):
		_progreso_levantar += delta
	else:
		_progreso_levantar = 0.0
	var duracion: float = companero.datos.tiempo_para_ser_levantado
	_hud.mostrar_accion("Mantén [%s] para levantar a %s" % [_tecla("interactuar"), companero.datos.nombre],
		_progreso_levantar / duracion)
	if _progreso_levantar >= duracion:
		_progreso_levantar = 0.0
		companero.levantar()
		_hud.ocultar_accion()
	return true


func _physics_process(delta: float) -> void:
	var cuadro := Engine.get_physics_frames()
	_tras_pausa = cuadro - _ultimo_cuadro > 1
	_ultimo_cuadro = cuadro
	if not is_on_floor():
		velocity.y -= _gravedad * delta

	_actualizar_agachado(delta)

	if derribado:
		velocity.x = move_toward(velocity.x, 0.0, datos.aceleracion_suelo * delta)
		velocity.z = move_toward(velocity.z, 0.0, datos.aceleracion_suelo * delta)
		move_and_slide()
		var companero := _companero()
		if companero and not _derrotado:
			_hud.mostrar_accion("%s viene a levantarte" % companero.datos.nombre, companero.progreso_ayuda())
		return

	if _pulsada("saltar") and is_on_floor() and not _agachado:
		velocity.y = datos.velocidad_salto

	if _pulsada("habilidad"):
		_habilidad.usar()
	_arma.multiplicador_dano = _habilidad.multiplicador_dano() * (1.0 + Partida.bonificacion(DatosMejora.Efecto.DANO))
	_regenerar(delta)
	_objetivo_demonio = _enemigo_mas_cercano() if _habilidad.en_descontrol() else null
	if _objetivo_demonio:
		_guiar_demonio(delta)
	_hud.mostrar_habilidad(_habilidad.datos, _habilidad.estado, _habilidad.restante(), _tecla("habilidad"))

	_mover_en_horizontal(delta)
	var forzada := _habilidad.velocidad_forzada()
	if forzada != Vector3.ZERO:
		velocity.x = forzada.x
		velocity.z = forzada.z
	move_and_slide()
	_controlar_arma()
	_buscar_botin()
	if _revisar_levantar_companero(delta):
		return
	if _botin_apuntado and _pulsada("interactuar"):
		_recoger(_botin_apuntado)
	elif _maquina_apuntada:
		_usar_maquina(_maquina_apuntada)


func _usar_maquina(maquina: MaquinaExpendedora) -> void:
	if not maquina.abierta:
		_hud.mostrar_accion("Máquina expendedora · Cerrada durante el combate", 0.0)
		return
	_hud.mostrar_accion("[%s] Máquina expendedora" % _tecla("interactuar"), 0.0)
	if _pulsada("interactuar"):
		_hud.ocultar_accion()
		maquina.abrir(self)


## Acción recién pulsada. En el primer cuadro tras una pausa no cuenta: la
## tecla que cerró la pantalla (Espacio en las conversaciones, E en la tienda)
## no debe saltar ni interactuar al volver al juego.
func _pulsada(accion: String) -> bool:
	return Input.is_action_just_pressed(accion) and not _tras_pausa


func _conectar_arma() -> void:
	_arma.excluir = [get_rid()]
	_arma.tirador = self
	_arma.disparo_realizado.connect(_camara.aplicar_disparo)
	_arma.municion_cambiada.connect(_hud.mostrar_municion)
	_arma.recarga_iniciada.connect(_hud.mostrar_recarga)
	_arma.recarga_terminada.connect(_hud.ocultar_recarga)
	_hud.mostrar_municion(_arma.en_cargador, _arma.en_reserva)


func _controlar_arma() -> void:
	if not Input.is_action_pressed("disparar"):
		_esperar_soltar_gatillo = false
	elif not _esperar_soltar_gatillo:
		_arma.apretar_gatillo(_pulsada("disparar"))

	if _pulsada("recargar"):
		_arma.recargar()

	var apuntando := Input.is_action_pressed("apuntar")
	_arma.apuntando = apuntando
	_camara.zoom_objetivo = _arma.datos.zoom if apuntando else 1.0


## Rayo corto desde la cámara que solo ve recogibles: el botín se elige mirándolo.
func _buscar_botin() -> void:
	var origen := _camara.global_position
	var consulta := PhysicsRayQueryParameters3D.create(
		origen, origen - _camara.global_basis.z * ALCANCE_RECOGER, MASCARA_RECOGIBLES)
	consulta.collide_with_areas = true
	consulta.collide_with_bodies = false
	var resultado := get_world_3d().direct_space_state.intersect_ray(consulta)
	var encontrado: BotinArma = null
	var maquina: MaquinaExpendedora = null
	if not resultado.is_empty():
		var padre := (resultado.collider as Node).get_parent()
		encontrado = padre as BotinArma
		maquina = padre as MaquinaExpendedora
	if maquina != _maquina_apuntada:
		_maquina_apuntada = maquina
		if maquina == null:
			_hud.ocultar_accion()
	if encontrado != _botin_apuntado:
		_botin_apuntado = encontrado
		_actualizar_tarjeta()


func _actualizar_tarjeta() -> void:
	if _botin_apuntado:
		_hud.mostrar_botin(_botin_apuntado.datos, _arma.datos, _inventario.hay_espacio())
	else:
		_hud.mostrar_botin(null)


## Con ranura libre, el arma se guarda y desaparece del suelo. Con el inventario
## lleno, reemplaza a la activa y la activa queda en el suelo.
func _recoger(botin: BotinArma) -> void:
	var recogida := botin.datos
	var municion := botin.municion
	if _inventario.hay_espacio():
		_inventario.agregar(recogida, municion)
		botin.queue_free()
		_botin_apuntado = null
	else:
		# El arma que se suelta conserva su munición: soltar y recoger no rellena gratis.
		var municion_anterior := Vector2i(_arma.en_cargador, _arma.en_reserva)
		var anterior := _inventario.reemplazar_activa(recogida, municion)
		_arma.equipar(recogida, municion.x, municion.y)
		botin.cambiar_datos(anterior, municion_anterior)
	Eventos.arma_recogida.emit(recogida)
	_actualizar_tarjeta()


## Arma comprada: se guarda si hay ranura libre. Devuelve false si no cabe.
func recibir_arma(datos: DatosArma) -> bool:
	if _inventario.agregar(datos) == -1:
		return false
	Eventos.arma_recogida.emit(datos)
	return true


func arma_equipada() -> DatosArma:
	return _arma.datos


func cantidad_armas() -> int:
	return _inventario.cantidad()


## Vende (saca) el arma en la mano y equipa la siguiente. Con una sola arma no
## se puede: el jugador nunca queda desarmado. Devuelve la vendida o null.
func sacar_arma_equipada() -> DatosArma:
	if _inventario.cantidad() < 2:
		return null
	var quitada := _inventario.quitar_activa(_inventario.vecina(1))
	var municion := _inventario.municion_activa()
	_arma.equipar(_inventario.arma_activa(), municion.x, municion.y)
	_actualizar_tarjeta()
	return quitada


## Consulta de los recogibles: solo vuelan hacia el jugador si los puede usar.
func puede_recoger(tipo: DatosRecogible.Tipo) -> bool:
	match tipo:
		DatosRecogible.Tipo.VIAL:
			var calma_sed := _habilidad.datos.reduccion_por_vial > 0.0 and _habilidad.medidor > 0.0
			return not _salud.muerto and (_salud.actual < _salud.vida_maxima or calma_sed)
		DatosRecogible.Tipo.MUNICION:
			return not _arma.reserva_llena() or _inventario.falta_municion()
	return true


func recoger_recogible(tipo: DatosRecogible.Tipo, cantidad: float) -> bool:
	if not puede_recoger(tipo):
		return false
	match tipo:
		DatosRecogible.Tipo.VIAL:
			curar(cantidad)
			_habilidad.reducir_medidor(_habilidad.datos.reduccion_por_vial)
		DatosRecogible.Tipo.MUNICION:
			_arma.agregar_reserva(cantidad)
			_inventario.agregar_municion(cantidad)
		DatosRecogible.Tipo.DINERO:
			Partida.sumar_dinero(roundi(cantidad))
	return true


func _girar_camara(desplazamiento: Vector2) -> void:
	# Con zoom, el mouse gira más despacio para apuntar con precisión.
	var sensibilidad := datos.sensibilidad_mouse * Opciones.sensibilidad / _camara.zoom_actual() * _control()
	rotate_y(-desplazamiento.x * sensibilidad)
	_cabeza.rotate_x(-desplazamiento.y * sensibilidad)
	var limite := deg_to_rad(datos.angulo_vertical_max)
	_cabeza.rotation.x = clampf(_cabeza.rotation.x, -limite, limite)


func _mover_en_horizontal(delta: float) -> void:
	var entrada := Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	# La entrada es local al jugador; basis la convierte a la dirección del mundo.
	var direccion := (transform.basis * Vector3(entrada.x, 0.0, entrada.y)).normalized() * _control()
	if _objetivo_demonio:
		var hacia := _objetivo_demonio.global_position - global_position
		hacia.y = 0.0
		if hacia.length() > DISTANCIA_DEMONIO:
			direccion = (direccion + hacia.normalized() * (1.0 - _control())).limit_length(1.0)
	var objetivo := Vector2(direccion.x, direccion.z) * _velocidad_deseada() * _habilidad.multiplicador_velocidad() \
		* (1.0 + Partida.bonificacion(DatosMejora.Efecto.VELOCIDAD))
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
	if derribado:
		altura_objetivo = ALTURA_DERRIBADO
	_altura_actual = lerpf(_altura_actual, altura_objetivo, datos.rapidez_agacharse * delta)
	_aplicar_altura()


func _aplicar_altura() -> void:
	var capsula := _colision.shape as CapsuleShape3D
	capsula.height = _altura_actual
	_colision.position.y = _altura_actual / 2.0
	_cabeza.position.y = _altura_actual - datos.margen_cabeza


## Aplica las mejoras compradas: vida máxima, recarga y medidor. El daño y la
## velocidad se consultan en cada cuadro.
func _aplicar_mejoras() -> void:
	_salud.cambiar_maximo(_vida_base + Partida.bonificacion(DatosMejora.Efecto.VIDA_MAXIMA))
	_arma.multiplicador_recarga = 1.0 / (1.0 + Partida.bonificacion(DatosMejora.Efecto.RECARGA))
	_habilidad.multiplicador_medidor = maxf(1.0 - Partida.bonificacion(DatosMejora.Efecto.MEDIDOR), 0.0)


func _regenerar(delta: float) -> void:
	_sin_dano += delta
	var por_segundo := Partida.bonificacion(DatosMejora.Efecto.REGENERACION)
	if por_segundo > 0.0 and _sin_dano >= Partida.PROGRESION.retraso_regeneracion:
		_salud.curar(por_segundo * delta)


## Fracción del control que tiene el jugador: 1 normalmente, menos en descontrol.
func _control() -> float:
	return _habilidad.datos.control_en_descontrol if _habilidad.en_descontrol() else 1.0


## Las armas con Hambre cobran posesión en cada recarga.
func _al_recargar(_duracion: float) -> void:
	if _arma.datos.tiene_efecto(DatosEfecto.Tipo.HAMBRE):
		_habilidad.sumar_medidor(_arma.datos.efecto.posesion_por_recarga)


func _enemigo_mas_cercano() -> Node3D:
	var mejor: Node3D = null
	var mejor_distancia := INF
	for enemigo: Node3D in get_tree().get_nodes_in_group("enemigos"):
		if enemigo.get("muerto"):
			continue
		var distancia := global_position.distance_squared_to(enemigo.global_position)
		if distancia < mejor_distancia:
			mejor = enemigo
			mejor_distancia = distancia
	return mejor


## El demonio gira la cámara hacia el enemigo y dispara cuando lo tiene en la mira.
func _guiar_demonio(delta: float) -> void:
	var punto := _objetivo_demonio.global_position + Vector3(0.0, 1.0, 0.0)
	var diferencia := punto - _cabeza.global_position
	var peso := 1.0 - exp(-_habilidad.datos.giro_descontrol * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-diferencia.x, -diferencia.z), peso)
	var inclinacion := atan2(diferencia.y, Vector2(diferencia.x, diferencia.z).length())
	_cabeza.rotation.x = lerp_angle(_cabeza.rotation.x, inclinacion, peso)
	var adelante := -_camara.global_basis.z
	if rad_to_deg(adelante.angle_to(diferencia)) < _habilidad.datos.angulo_disparo_descontrol:
		_arma.apretar_gatillo(true)


func _tecla(accion: String) -> String:
	for evento in InputMap.action_get_events(accion):
		if evento is InputEventKey:
			return evento.as_text_physical_keycode()
	return accion


func _capturar_mouse(capturar: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capturar else Input.MOUSE_MODE_VISIBLE


func _mouse_capturado() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
