class_name Recogible
extends Node3D
## Munición, vial de sangre o dinero en el suelo. Si el jugador se acerca y lo
## puede usar, vuela hacia él y se recoge solo. Si no lo puede usar (vida llena,
## munición llena), se queda en el suelo para después.

const ACELERACION_ATRACCION := 30.0
const VELOCIDAD_MAXIMA_ATRACCION := 14.0
const DISTANCIA_RECOGER := 0.6
const ALTURA_DESTINO := 0.9

@export var datos: DatosRecogible
## Cantidad concreta. Negativa: se usa la de los datos.
var cantidad := -1.0

@onready var _modelo: MeshInstance3D = $Modelo

var _tiempo := randf() * TAU
var _velocidad := 0.0


func _ready() -> void:
	_modelo.mesh = datos.malla
	if cantidad < 0.0:
		cantidad = datos.cantidad


func _physics_process(delta: float) -> void:
	_tiempo += delta
	_modelo.rotation.y += delta * 2.0
	_modelo.position.y = 0.3 + sin(_tiempo * 3.0) * 0.05

	var jugador := get_tree().get_first_node_in_group("jugador") as Node3D
	if jugador == null or not jugador.puede_recoger(datos.tipo):
		_velocidad = 0.0
		return
	var destino := jugador.global_position + Vector3(0.0, ALTURA_DESTINO, 0.0)
	var distancia := global_position.distance_to(destino)
	if distancia <= DISTANCIA_RECOGER:
		if jugador.recoger_recogible(datos.tipo, cantidad):
			Sonido.reproducir("dinero" if datos.tipo == DatosRecogible.Tipo.DINERO else "recoger")
			queue_free()
	elif distancia <= datos.radio_atraccion:
		_velocidad = minf(_velocidad + ACELERACION_ATRACCION * delta, VELOCIDAD_MAXIMA_ATRACCION)
		global_position = global_position.move_toward(destino, _velocidad * delta)
	else:
		_velocidad = 0.0
