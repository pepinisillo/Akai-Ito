class_name BotinArma
extends Node3D
## Arma tirada en el suelo. Gira, flota y muestra un haz del color de su rareza.
## Se recoge mirándola de cerca y usando la acción «interactuar».

## Las rarezas con este orden o más muestran el haz de luz.
const ORDEN_MINIMO_HAZ := 1
const ESCALA_MODELO := 1.8

@export var datos: DatosArma
## Munición que le queda (cargador, reserva). Llena si nunca se usó.
var municion := InventarioArmas.MUNICION_LLENA

@onready var _modelo: MeshInstance3D = $Modelo
@onready var _haz: MeshInstance3D = $Haz
@onready var _nombre: Label3D = $Nombre

var _tiempo := randf() * TAU


func _ready() -> void:
	if datos:
		_actualizar()


func cambiar_datos(nuevos: DatosArma, municion_nueva := InventarioArmas.MUNICION_LLENA) -> void:
	datos = nuevos
	municion = municion_nueva
	_actualizar()


func _process(delta: float) -> void:
	_tiempo += delta
	_modelo.rotation.y += delta * 1.2
	_modelo.position.y = 0.4 + sin(_tiempo * 2.0) * 0.06


func _actualizar() -> void:
	var color := datos.color()
	var tamano := (datos.tipo.tamano_modelo if datos.tipo else Vector3(0.07, 0.09, 0.3)) * ESCALA_MODELO

	var material_modelo := StandardMaterial3D.new()
	material_modelo.albedo_color = color.darkened(0.25)
	material_modelo.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material_modelo.specular_mode = BaseMaterial3D.SPECULAR_TOON
	var malla := BoxMesh.new()
	malla.size = tamano
	malla.material = material_modelo
	_modelo.mesh = malla

	var material_haz := StandardMaterial3D.new()
	material_haz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_haz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_haz.albedo_color = Color(color, 0.35)
	(_haz.mesh as CylinderMesh).material = material_haz
	_haz.visible = datos.rareza != null and datos.rareza.orden >= ORDEN_MINIMO_HAZ

	_nombre.text = datos.nombre
	_nombre.modulate = color
