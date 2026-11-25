extends Node3D
## Modelo de los Jinetes, generado por código con Mallas.
##
## Diseño propio del juego: bestias de caparazón ceniza en placas, cráneo
## alargado con seis ojos rojos y mandíbulas curvas, patas de tres tramos
## terminadas en garra, púas de hueso en el lomo, cola segmentada y venas
## rojas que brillan. El núcleo (punto débil) lo pone la escena del enemigo;
## el modelo deja una corona de hueso a su alrededor.
##
## Se construye a la medida del Jinete grande (cuerpo a 1,35 m) y se escala
## para las otras variantes. Mira hacia −Z.

@export var escala := 1.0
## Más púas y un segundo par de cuernos (para el colosal).
@export var adornado := false
## Posición del núcleo a escala del Jinete grande, para dejarle hueco.
@export var nucleo := Vector3(0, 1.95, 0.4)

var _caparazon := Mallas.material_foto("roca_musgo", Color(0.42, 0.38, 0.42), 1.5, 0.0, false, 1.4)
var _caparazon_claro := Mallas.material_foto("concreto_picado", Color(0.5, 0.46, 0.48), 1.8, 0.0, false, 1.4)
var _hueso := Mallas.material_foto("concreto_picado", Color(1.0, 0.93, 0.8), 2.5, 0.0, false, 0.8)
var _brillo := Mallas.material_brillante(Color(1.0, 0.12, 0.1), 2.5)


func _ready() -> void:
	scale = Vector3.ONE * escala
	_construir()
	_crear_animaciones()


func _clave(nombre: String) -> String:
	return "jinete_%s_%s" % [adornado, nombre]


func _pieza(padre: Node3D, malla: Mesh, posicion := Vector3.ZERO, giro := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.position = posicion
	m.rotation = giro
	padre.add_child(m)
	return m


func _pivote(padre: Node3D, nombre: String, posicion: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nombre
	n.position = posicion
	padre.add_child(n)
	return n


func _construir() -> void:
	var cuerpo := _pivote(self, "Cuerpo", Vector3(0, 1.35, 0))
	_pieza(cuerpo, Mallas.cache(_clave("cuerpo"), _malla_cuerpo))
	var cabeza := _pivote(cuerpo, "Cabeza", Vector3(0, 0.12, -0.95))
	_pieza(cabeza, Mallas.cache(_clave("craneo"), _malla_craneo)).scale = Vector3.ONE * 0.8
	for lado in [-1.0, 1.0]:
		var mandibula := _pivote(cabeza, "MandibulaI" if lado < 0 else "MandibulaD", Vector3(0.16 * lado, -0.12, -0.45))
		_pieza(mandibula, Mallas.cache(_clave("mandibula%d" % lado), func() -> Mesh: return Mallas.tubo(
			PackedVector3Array([Vector3.ZERO, Vector3(0.07 * lado, -0.06, -0.22), Vector3(-0.03 * lado, -0.1, -0.42), Vector3(-0.1 * lado, -0.06, -0.5)]),
			PackedFloat32Array([0.07, 0.05, 0.03, 0.0]), 7, _hueso, true)))
	var cola := _pivote(cuerpo, "Cola", Vector3(0, 0.05, 0.95))
	_pieza(cola, Mallas.cache(_clave("cola"), _malla_cola))
	var nombres := ["PataDelanteraI", "PataDelanteraD", "PataTraseraI", "PataTraseraD"]
	for i in 4:
		var lado := -1.0 if i % 2 == 0 else 1.0
		var delante := i < 2
		var pata := _pivote(self, nombres[i], Vector3(0.48 * lado, 1.25, -0.6 if delante else 0.62))
		_pieza(pata, Mallas.cache(_clave("pata%d%s" % [lado, delante]), func() -> Mesh: return _malla_pata(lado, delante)))


func _malla_cuerpo() -> Mesh:
	var partes := []
	# Placas del caparazón a lo largo del cuerpo (tornos acostados sobre Z).
	var acostar := Basis(Vector3.RIGHT, -PI / 2)
	var placas := [[0.72, 0.78], [0.3, 1.0], [-0.12, 0.97], [-0.52, 0.82]]
	for i in placas.size():
		var z: float = placas[i][0]
		var f: float = placas[i][1]
		partes.append([Mallas.torno(PackedVector2Array([Vector2(0.0, -0.3), Vector2(0.42, -0.26), Vector2(0.6, -0.05),
			Vector2(0.58, 0.12), Vector2(0.44, 0.28), Vector2(0.0, 0.34)]), 10, Vector2(1.0, 0.82),
			_caparazon if i % 2 == 0 else _caparazon_claro, true),
			Transform3D(acostar.scaled(Vector3(f, f, f)), Vector3(0, 0.02, z))])
	# Vientre
	partes.append([Mallas.torno(PackedVector2Array([Vector2(0.0, -0.95), Vector2(0.32, -0.7), Vector2(0.42, 0.0),
		Vector2(0.3, 0.75), Vector2(0.0, 0.95)]), 10, Vector2(1.0, 0.6), _hueso, true),
		Transform3D(acostar, Vector3(0, -0.22, 0))])
	# Corona de hueso alrededor del núcleo
	var hueco := nucleo - Vector3(0, 1.35, 0)
	for k in 7:
		var a := TAU * k / 7.0
		var base := hueco + Vector3(cos(a) * 0.26, -0.22, sin(a) * 0.26)
		partes.append([Mallas.tubo(PackedVector3Array([base, base + Vector3(cos(a) * 0.08, 0.16, sin(a) * 0.08)]),
			PackedFloat32Array([0.06, 0.0]), 6, _hueso, true), Transform3D()])
	# Púas del lomo, sin tapar el núcleo
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var cantidad := 9 if adornado else 6
	for k in cantidad:
		var z := lerpf(-0.75, 0.95, float(k) / (cantidad - 1))
		if absf(z - hueco.z) < 0.3:
			continue
		var alto := azar.randf_range(0.3, 0.5) * (1.4 if adornado else 1.0)
		var base := Vector3(0, 0.3, z)
		partes.append([Mallas.tubo(PackedVector3Array([base, base + Vector3(0, alto * 0.6, alto * 0.15), base + Vector3(0, alto, alto * 0.5)]),
			PackedFloat32Array([0.09, 0.05, 0.0]), 6, _hueso, true), Transform3D()])
		for lado in [-1.0, 1.0]:
			var b := Vector3(0.38 * lado, 0.2, z + 0.05)
			partes.append([Mallas.tubo(PackedVector3Array([b, b + Vector3(0.12 * lado, alto * 0.45, alto * 0.25)]),
				PackedFloat32Array([0.05, 0.0]), 5, _hueso, true), Transform3D()])
	# Venas que brillan en los costados
	for lado in [-1.0, 1.0]:
		var vena := PackedVector3Array()
		var radios := PackedFloat32Array()
		for k in 9:
			var z := lerpf(-0.75, 0.85, k / 8.0)
			vena.append(Vector3(0.575 * lado * (1.0 - absf(z) * 0.2), 0.02 + sin(k * 1.7) * 0.07, z))
			radios.append(0.022)
		partes.append([Mallas.tubo(vena, radios, 5, _brillo), Transform3D()])
	return Mallas.unir(partes)


func _malla_craneo() -> Mesh:
	var partes := [
		[Mallas.torno(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.27, 0.02), Vector2(0.32, 0.22), Vector2(0.26, 0.48),
			Vector2(0.14, 0.7), Vector2(0.05, 0.78), Vector2(0.0, 0.8)]), 10, Vector2(1.0, 0.72), _hueso, true),
			Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, 0.05))],
		# Placa de la frente
		[Mallas.torno(PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.28, 0.05), Vector2(0.25, 0.3), Vector2(0.0, 0.42)]),
			8, Vector2(1.0, 0.45), _caparazon, true),
			Transform3D(Basis(Vector3.RIGHT, -PI / 2 - 0.25), Vector3(0, 0.12, 0.05))],
	]
	for lado in [-1.0, 1.0]:
		for k in 3:
			partes.append([Mallas.torno(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.055, 0.0), Vector2(0.0, 0.05)]), 8,
				Vector2.ONE, _brillo), Transform3D(Basis(), Vector3((0.2 - k * 0.035) * lado, 0.1 + k * 0.03, -0.18 - k * 0.12))])
		partes.append([Mallas.tubo(PackedVector3Array([Vector3(0.15 * lado, 0.16, -0.05), Vector3(0.3 * lado, 0.38, 0.1),
			Vector3(0.34 * lado, 0.5, 0.42)]), PackedFloat32Array([0.075, 0.05, 0.0]), 7, _hueso, true), Transform3D()])
		if adornado:
			partes.append([Mallas.tubo(PackedVector3Array([Vector3(0.22 * lado, 0.02, 0.05), Vector3(0.5 * lado, 0.1, 0.1),
				Vector3(0.62 * lado, 0.35, 0.0)]), PackedFloat32Array([0.07, 0.05, 0.0]), 7, _hueso, true), Transform3D()])
	return Mallas.unir(partes)


func _malla_cola() -> Mesh:
	var puntos := PackedVector3Array([Vector3.ZERO, Vector3(0, -0.05, 0.4), Vector3(0, -0.25, 0.8), Vector3(0, -0.55, 1.05), Vector3(0, -0.8, 1.15)])
	var partes := [[Mallas.tubo(puntos, PackedFloat32Array([0.26, 0.2, 0.13, 0.07, 0.0]), 8, _caparazon, true), Transform3D()]]
	for k in range(1, 4):
		var p := puntos[k]
		partes.append([Mallas.tubo(PackedVector3Array([p + Vector3(0, 0.15 - k * 0.03, 0), p + Vector3(0, 0.32 - k * 0.05, 0.12)]),
			PackedFloat32Array([0.05, 0.0]), 5, _hueso, true), Transform3D()])
	return Mallas.unir(partes)


func _malla_pata(lado: float, delante: bool) -> Mesh:
	var z := -0.08 if delante else 0.08
	var hombro := Vector3.ZERO
	var rodilla := Vector3(0.32 * lado, 0.22, z)
	var tobillo := Vector3(0.44 * lado, -0.72, z * 2.0)
	var garra := Vector3(0.38 * lado, -1.25, z * 2.0 - 0.12)
	var partes := [
		[Mallas.tubo(PackedVector3Array([hombro, rodilla]), PackedFloat32Array([0.17, 0.12]), 8, _caparazon, true), Transform3D()],
		[Mallas.tubo(PackedVector3Array([rodilla, rodilla.lerp(tobillo, 0.5) + Vector3(0.04 * lado, 0, 0), tobillo]),
			PackedFloat32Array([0.12, 0.1, 0.08]), 8, _caparazon_claro, true), Transform3D()],
		[Mallas.tubo(PackedVector3Array([tobillo, garra]), PackedFloat32Array([0.08, 0.0]), 7, _hueso, true), Transform3D()],
		# Espolón de la rodilla
		[Mallas.tubo(PackedVector3Array([rodilla, rodilla + Vector3(0.12 * lado, 0.22, 0.1)]), PackedFloat32Array([0.07, 0.0]), 6, _hueso, true), Transform3D()],
	]
	return Mallas.unir(partes)


func _crear_animaciones() -> void:
	var animador := AnimationPlayer.new()
	animador.name = "Animador"
	add_child(animador)
	# Los grandes se mueven más lento; los pequeños, más rápido.
	animador.speed_scale = clampf(1.0 / sqrt(escala), 0.5, 1.6)
	var libreria := AnimationLibrary.new()
	var g := 0.38

	var caminar := _animacion(0.9)
	for nombre in ["PataDelanteraI", "PataTraseraD"]:
		_pista(caminar, nombre + ":rotation", [0.0, Vector3(g, 0, 0), 0.45, Vector3(-g, 0, 0), 0.9, Vector3(g, 0, 0)])
	for nombre in ["PataDelanteraD", "PataTraseraI"]:
		_pista(caminar, nombre + ":rotation", [0.0, Vector3(-g, 0, 0), 0.45, Vector3(g, 0, 0), 0.9, Vector3(-g, 0, 0)])
	_pista(caminar, "Cuerpo:position", [0.0, Vector3(0, 1.35, 0), 0.225, Vector3(0, 1.41, 0), 0.45, Vector3(0, 1.35, 0), 0.675, Vector3(0, 1.41, 0), 0.9, Vector3(0, 1.35, 0)])
	_pista(caminar, "Cuerpo/Cabeza:rotation", [0.0, Vector3(0, 0.08, 0), 0.45, Vector3(0, -0.08, 0), 0.9, Vector3(0, 0.08, 0)])
	_pista(caminar, "Cuerpo/Cola:rotation", [0.0, Vector3(0, -0.2, 0), 0.45, Vector3(0, 0.2, 0), 0.9, Vector3(0, -0.2, 0)])
	libreria.add_animation("caminar", caminar)

	var reposo := _animacion(2.0)
	for nombre in ["PataDelanteraI", "PataTraseraD", "PataDelanteraD", "PataTraseraI"]:
		_pista(reposo, nombre + ":rotation", [0.0, Vector3.ZERO, 2.0, Vector3.ZERO])
	_pista(reposo, "Cuerpo:position", [0.0, Vector3(0, 1.35, 0), 1.0, Vector3(0, 1.3, 0), 2.0, Vector3(0, 1.35, 0)])
	_pista(reposo, "Cuerpo/Cabeza:rotation", [0.0, Vector3.ZERO, 1.0, Vector3(0.12, 0, 0), 2.0, Vector3.ZERO])
	_pista(reposo, "Cuerpo/Cola:rotation", [0.0, Vector3(0, -0.1, 0), 1.0, Vector3(0.05, 0.1, 0), 2.0, Vector3(0, -0.1, 0)])
	for lado in ["I", "D"]:
		var s := 1.0 if lado == "I" else -1.0
		_pista(reposo, "Cuerpo/Cabeza/Mandibula%s:rotation" % lado, [0.0, Vector3.ZERO, 0.5, Vector3(0, 0.3 * s, 0), 0.8, Vector3.ZERO, 2.0, Vector3.ZERO])
	libreria.add_animation("reposo", reposo)
	animador.add_animation_library("", libreria)
	animador.play("reposo")


static func _animacion(duracion: float) -> Animation:
	var a := Animation.new()
	a.length = duracion
	a.loop_mode = Animation.LOOP_LINEAR
	return a


static func _pista(animacion: Animation, ruta: String, claves: Array) -> void:
	var pista := animacion.add_track(Animation.TYPE_VALUE)
	animacion.track_set_path(pista, NodePath(ruta))
	animacion.track_set_interpolation_type(pista, Animation.INTERPOLATION_CUBIC)
	for i in range(0, claves.size(), 2):
		animacion.track_insert_key(pista, claves[i], claves[i + 1])
