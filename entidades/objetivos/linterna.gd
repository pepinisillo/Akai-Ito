class_name Linterna
extends Node3D
## Linterna roja que se apaga a balazos. Mientras está encendida atrae enemigos
## (lo gestiona AtraccionLinternas). Su zona de golpe está en la capa 5, así
## que las balas del jugador la dañan como a un enemigo.

const COLOR_APAGADA := Color(0.15, 0.13, 0.13)

@onready var _salud: Salud = $Salud
@onready var _farol: MeshInstance3D = $Modelo/Farol
@onready var _luz: OmniLight3D = $Luz

var encendida := true


func configurar(vida: float) -> void:
	_salud.configurar(vida)


func _ready() -> void:
	_salud.murio.connect(_apagar)
	_construir_modelo()


## Farol de piedra generado por código: base, columna, plataforma, caja de luz
## con paneles de papel (el nodo Farol, que se apaga), tejadillo de aleros
## levantados y remate. La caja de luz queda a 2,25 m, donde están la zona de
## golpe y la luz.
func _construir_modelo() -> void:
	($Modelo/Poste as MeshInstance3D).mesh = Mallas.cache("linterna_piedra", _malla_piedra)
	($Modelo/Poste as MeshInstance3D).position = Vector3.ZERO
	_farol.mesh = Mallas.cache("linterna_papel", func() -> Mesh:
		# Un torno de 4 lados es un prisma cuadrado.
		return Mallas.torno(PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.27, -0.2), Vector2(0.27, 0.2), Vector2(0.0, 0.2)]),
			4, Vector2.ONE, Mallas.material_brillante(Color(1.0, 0.3, 0.16), 2.2), true))
	_farol.rotation.y = PI / 4


static func _malla_piedra() -> Mesh:
	var piedra := Mallas.material_textura("roca_musgo", 1.2, Color(0.78, 0.78, 0.76), 0.45)
	var cuadrado := func(perfil: PackedVector2Array) -> Mesh:
		return Mallas.torno(perfil, 4, Vector2.ONE, piedra, true)
	var hexagono := func(perfil: PackedVector2Array) -> Mesh:
		return Mallas.torno(perfil, 6, Vector2.ONE, piedra, true)
	var giro := Basis(Vector3.UP, PI / 4)
	var partes := [
		# Base escalonada
		[cuadrado.call(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 0.16), Vector2(0.5, 0.2), Vector2(0.0, 0.2)])), Transform3D(giro, Vector3.ZERO)],
		[hexagono.call(PackedVector2Array([Vector2(0.0, 0.2), Vector2(0.38, 0.2), Vector2(0.4, 0.3), Vector2(0.3, 0.38), Vector2(0.0, 0.38)])), Transform3D()],
		# Columna con anillos
		[Mallas.torno(PackedVector2Array([Vector2(0.0, 0.38), Vector2(0.17, 0.38), Vector2(0.15, 1.0), Vector2(0.15, 1.45), Vector2(0.0, 1.45)]),
			10, Vector2.ONE, piedra), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.19, 0.0), Vector2(0.19, 0.06), Vector2(0.0, 0.06)]), 10, Vector2.ONE, piedra, true),
			Transform3D(Basis(), Vector3(0, 0.95, 0))],
		# Plataforma que sostiene la caja de luz
		[hexagono.call(PackedVector2Array([Vector2(0.0, 1.45), Vector2(0.2, 1.45), Vector2(0.46, 1.9), Vector2(0.46, 2.0), Vector2(0.0, 2.0)])), Transform3D()],
		# Tejadillo con aleros levantados y remate
		[hexagono.call(PackedVector2Array([Vector2(0.0, 2.48), Vector2(0.4, 2.48), Vector2(0.62, 2.52), Vector2(0.64, 2.58),
			Vector2(0.42, 2.66), Vector2(0.16, 2.86), Vector2(0.0, 2.9)])), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.0, 2.88), Vector2(0.07, 2.9), Vector2(0.1, 2.98), Vector2(0.06, 3.06), Vector2(0.0, 3.1)]),
			8, Vector2.ONE, piedra), Transform3D()],
	]
	# Pilares de la caja de luz, en las esquinas, dejando ver el papel
	for k in 4:
		var a := TAU * k / 4.0
		var p := Vector3(cos(a) * 0.33, 2.0, sin(a) * 0.33)
		partes.append([cuadrado.call(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.07, 0.48), Vector2(0.0, 0.48)])),
			Transform3D(giro, p)])
	# Puntas de los aleros
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var p := Vector3(cos(a) * 0.6, 2.57, sin(a) * 0.6)
		partes.append([Mallas.tubo(PackedVector3Array([p, p + Vector3(cos(a) * 0.08, 0.1, sin(a) * 0.08)]),
			PackedFloat32Array([0.05, 0.0]), 5, piedra, true), Transform3D()])
	return Mallas.unir(partes)


func _apagar() -> void:
	encendida = false
	$ZonaGolpe.desactivar()
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_APAGADA
	_farol.material_override = material
	_luz.visible = false
	Sonido.reproducir_en("impacto", global_position, 4.0)
	Eventos.linterna_apagada.emit(self)
