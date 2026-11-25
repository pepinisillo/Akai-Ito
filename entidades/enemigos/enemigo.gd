class_name Enemigo
extends CharacterBody3D
## Base común de los enemigos: vida, zonas de golpe, barra de vida, destello al
## recibir daño, navegación y muerte.
##
## Cada enemigo concreto sobrescribe _decidir(), que devuelve la velocidad
## horizontal deseada en cada cuadro, y si hace falta _animar().

signal murio(enemigo: Enemigo)

## Cada cuánto se recalcula la ruta. Recalcularla en cada cuadro es innecesario.
const INTERVALO_RUTA := 0.2
const DURACION_DESTELLO_GOLPE := 0.08
## Capa 1 (mundo): lo único que tapa la vista.
const MASCARA_VISION := 0b1
## Cada cuánto se vuelve a elegir al aliado más cercano como objetivo.
const INTERVALO_OBJETIVO := 0.5
## Alturas de referencia sobre los pies del objetivo.
const ALTURA_PECHO_OBJETIVO := 1.2
const ALTURA_CABEZA_OBJETIVO := 1.6

@export var datos: DatosEnemigo

@onready var _salud: Salud = $Salud
@onready var _navegador: NavigationAgent3D = $Navegador
@onready var _modelo: Node3D = $Modelo
@onready var _barra_vida: GeometryInstance3D = $BarraVida
@onready var _material_golpe: Material = preload("res://entidades/enemigos/material_golpe.tres")

var muerto := false
var _gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _zonas: Array[ZonaGolpe] = []
var _mallas: Array[GeometryInstance3D] = []
var _temporizador_ruta := 0.0
var _temporizador_objetivo := 0.0
var _destello_restante := 0.0
var _objetivo: Node3D
## AnimationPlayer del modelo externo, si lo hay.
var _animador: AnimationPlayer


func _ready() -> void:
	_animador = ModeloExterno.cargar(_modelo, id_modelo(), datos.modelo)
	_salud.configurar(datos.vida)
	for nodo in find_children("*", "Area3D", true, false):
		if nodo is ZonaGolpe:
			_zonas.append(nodo)
			if nodo.es_punto_debil:
				nodo.multiplicador = datos.multiplicador_punto_debil
	for nodo in _modelo.find_children("*", "GeometryInstance3D", true, false):
		_mallas.append(nodo)
	_salud.cambio.connect(_al_cambiar_vida)
	_salud.dano_recibido.connect(_al_recibir_dano)
	_salud.murio.connect(_al_morir)
	_barra_vida.visible = false


func _physics_process(delta: float) -> void:
	_actualizar_destello(delta)
	if muerto:
		return

	if not is_on_floor():
		velocity.y -= _gravedad * delta

	_temporizador_objetivo -= delta
	if _temporizador_objetivo <= 0.0 or not _objetivo_valido(_objetivo):
		_temporizador_objetivo = INTERVALO_OBJETIVO
		_objetivo = _buscar_objetivo()
	var deseada := _decidir(delta)
	var horizontal := Vector2(velocity.x, velocity.z).move_toward(
		Vector2(deseada.x, deseada.z), _aceleracion_actual() * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	move_and_slide()
	_animar(delta)
	ModeloExterno.animar(_animador, _animaciones_modelo())


## Velocidad horizontal deseada. Cada enemigo la sobrescribe.
func _decidir(_delta: float) -> Vector3:
	return Vector3.ZERO


func _animar(_delta: float) -> void:
	pass


## Nombre del tipo de enemigo para buscar su modelo: el del archivo de datos.
func id_modelo() -> String:
	return datos.resource_path.get_file().get_basename()


## Animaciones del modelo externo, de la preferida a la de respaldo.
## Los enemigos con estados propios (aviso, ataque) la sobrescriben.
func _animaciones_modelo() -> Array[String]:
	if Vector2(velocity.x, velocity.z).length() > 0.5:
		return ["caminar", "reposo"]
	return ["reposo"]


## Aceleración horizontal. Los enemigos que embisten la suben para arrancar en seco.
func _aceleracion_actual() -> float:
	return datos.aceleracion


## Se llama al morir, antes de la animación (por ejemplo, para soltar una cobertura).
func _antes_de_morir() -> void:
	pass


## El aliado (jugador o compañero) más cercano que siga en pie.
func _buscar_objetivo() -> Node3D:
	var mejor: Node3D = null
	var mejor_distancia := INF
	for aliado: Node3D in get_tree().get_nodes_in_group("aliados"):
		if not _objetivo_valido(aliado):
			continue
		var distancia := global_position.distance_to(aliado.global_position)
		if aliado.has_method("factor_prioridad"):
			distancia *= aliado.factor_prioridad()
		if distancia < mejor_distancia:
			mejor = aliado
			mejor_distancia = distancia
	return mejor


func _objetivo_valido(aliado: Node3D) -> bool:
	return is_instance_valid(aliado) and aliado.is_inside_tree() \
		and (not aliado.has_method("puede_ser_objetivo") or aliado.puede_ser_objetivo())


func _distancia_a(punto: Vector3) -> float:
	var diferencia := punto - global_position
	diferencia.y = 0.0
	return diferencia.length()


func _distancia_al_objetivo() -> float:
	return _distancia_a(_objetivo.global_position)


func _pecho_objetivo() -> Vector3:
	return _objetivo.global_position + Vector3(0.0, ALTURA_PECHO_OBJETIVO, 0.0)


func _cabeza_objetivo() -> Vector3:
	return _objetivo.global_position + Vector3(0.0, ALTURA_CABEZA_OBJETIVO, 0.0)


func _punto_ojos() -> Vector3:
	return _modelo.global_position + Vector3(0.0, datos.altura_ojos, 0.0)


## Dirección horizontal hacia el siguiente punto de la ruta hacia «destino».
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
	# Con rotación 0, el modelo mira hacia -Z; atan2 da el ángulo para mirar a «direccion».
	var angulo := atan2(-direccion.x, -direccion.z)
	rotation.y = rotate_toward(rotation.y, angulo, deg_to_rad(datos.velocidad_giro) * delta)


## true si ninguna pared se interpone entre los dos puntos. El objetivo actual no
## cuenta como pared (un objetivo de defensa está en la capa del mundo).
func _hay_vision(desde: Vector3, hasta: Vector3) -> bool:
	var excluir: Array[RID] = []
	if _objetivo is CollisionObject3D:
		excluir.append((_objetivo as CollisionObject3D).get_rid())
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, MASCARA_VISION, excluir)
	return get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _al_cambiar_vida(actual: float, maxima: float) -> void:
	_barra_vida.visible = actual < maxima and actual > 0.0
	_barra_vida.set_instance_shader_parameter("progreso", actual / maxima)


func _al_recibir_dano(_cantidad: float, _es_critico: bool) -> void:
	_destello_restante = DURACION_DESTELLO_GOLPE


func _actualizar_destello(delta: float) -> void:
	if _destello_restante <= 0.0:
		return
	_destello_restante -= delta
	var material := _material_golpe if _destello_restante > 0.0 else null
	for malla in _mallas:
		malla.material_overlay = material


func _al_morir() -> void:
	muerto = true
	for zona in _zonas:
		zona.desactivar()
	set_deferred("collision_layer", 0)
	_antes_de_morir()
	ModeloExterno.animar(_animador, ["morir"])
	Sonido.reproducir_en("muerte", global_position)
	murio.emit(self)
	Eventos.enemigo_muerto.emit(self, datos)

	var animacion := create_tween()
	animacion.tween_property(_modelo, "rotation:x", deg_to_rad(80.0), 0.35)
	animacion.tween_interval(0.8)
	animacion.tween_property(_modelo, "scale", Vector3.ONE * 0.01, 0.3)
	animacion.tween_callback(queue_free)
