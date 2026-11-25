extends Node3D
## Modelo de los vampiros, generado por código con Mallas.
##
## Diseño propio del juego: guardias de abrigo largo oscuro con ribetes
## carmesí, piel pálida, orejas puntiagudas y ojos rojos que brillan.
## Tres variantes: soldado (sable al cinto), tirador (capucha, bufanda y rifle)
## y noble (abrigo hasta los tobillos, capa, adornos dorados y espada larga).
##
## Esqueleto simple de nodos (Torso, Cabeza, brazos y piernas) que anima el
## AnimationPlayer con «reposo» y «caminar». Mira hacia −Z y mide 1,8 m antes
## de la escala de la variante.

enum Variante { SOLDADO, TIRADOR, NOBLE }

const ALTURA_CADERA := 0.92
## Cuánto baja el tirador al agacharse tras una cobertura (sus zonas de golpe
## bajan lo mismo; ver VampiroTirador).
const BAJADA_AGACHADO := 0.6
const ALTURA_HOMBRO := 1.42
const ALTURA_CUELLO := 1.52

@export var variante := Variante.SOLDADO

var _abrigo: Color
var _ribete: Color
var _pelo: Color
var _piel := Color(0.72, 0.68, 0.7)
var _pantalon := Color(0.11, 0.11, 0.13)
var _bota := Color(0.06, 0.06, 0.07)
var _metal := Color(0.36, 0.37, 0.41)
var _oro := Color(0.8, 0.63, 0.26)


func _ready() -> void:
	match variante:
		Variante.SOLDADO:
			_abrigo = Color(0.17, 0.18, 0.22)
			_ribete = Color(0.58, 0.07, 0.1)
			_pelo = Color(0.33, 0.31, 0.36)
		Variante.TIRADOR:
			_abrigo = Color(0.2, 0.21, 0.19)
			_ribete = Color(0.5, 0.06, 0.09)
			_pelo = Color(0.25, 0.23, 0.26)
		Variante.NOBLE:
			_abrigo = Color(0.08, 0.07, 0.09)
			_ribete = Color(0.36, 0.04, 0.08)
			_pelo = Color(0.16, 0.1, 0.13)
			scale = Vector3.ONE * 1.27
	_construir()
	_crear_animaciones()


## Tela del abrigo con textura de tejido teñida del color de la variante.
func _tela(color: Color, doble_cara := false) -> Material:
	return Mallas.material_foto("tela_abrigo", Color(color.r * 2.2, color.g * 2.2, color.b * 2.2), 5.0, 0.0, doble_cara, 0.8)


func _cuero(color: Color) -> Material:
	return Mallas.material_foto("cuero_marron", Color(color.r * 3.0, color.g * 3.0, color.b * 3.0), 6.0, 0.0, false, 0.8)


func _metal_foto(color: Color) -> Material:
	return Mallas.material_foto("metal_placa", Color(color.r * 1.8, color.g * 1.8, color.b * 1.8), 10.0, 0.85)


func _clave(nombre: String) -> String:
	return "vampiro_%d_%s" % [variante, nombre]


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
	var noble := variante == Variante.NOBLE
	var tirador := variante == Variante.TIRADOR
	for lado in [-1.0, 1.0]:
		_pierna(_pivote(self, "PiernaI" if lado < 0 else "PiernaD", Vector3(0.11 * lado, ALTURA_CADERA, 0)))
	var torso := _pivote(self, "Torso", Vector3.ZERO)
	_pieza(torso, Mallas.cache(_clave("torso"), _malla_torso), Vector3(0, ALTURA_CADERA, 0))
	_pieza(torso, Mallas.cache(_clave("faldon"), _malla_faldon), Vector3(0, ALTURA_CADERA, 0))
	if tirador:
		_pieza(torso, Mallas.cache(_clave("esclavina"), _malla_esclavina), Vector3(0, ALTURA_CADERA, 0))
	for lado in [-1.0, 1.0]:
		var brazo := _pivote(torso, "BrazoI" if lado < 0 else "BrazoD", Vector3(0.25 * lado, ALTURA_HOMBRO, 0))
		_brazo(brazo, lado)
	var cabeza := _pivote(torso, "Cabeza", Vector3(0, ALTURA_CUELLO, 0))
	_pieza(cabeza, Mallas.cache(_clave("cabeza"), _malla_cabeza))
	if tirador:
		_pieza(cabeza, Mallas.cache(_clave("capucha"), _malla_capucha))
	else:
		_pieza(cabeza, Mallas.cache(_clave("pelo"), _malla_pelo))
	if noble:
		_pieza(cabeza, Mallas.cache(_clave("diadema"), _malla_diadema))
		_pieza(torso, Mallas.cache(_clave("capa"), _malla_capa), Vector3(0, ALTURA_HOMBRO + 0.04, 0.14))
	match variante:
		Variante.SOLDADO:
			# Vaina vacía en la cadera y el sable desenvainado en la mano derecha
			_pieza(torso, Mallas.cache(_clave("vaina"), _malla_vaina), Vector3(-0.22, ALTURA_CADERA, -0.02), Vector3(0.35, 0, 0.08))
			var mano_sable := get_node("Torso/BrazoD") as Node3D
			_pieza(mano_sable, Mallas.cache(_clave("sable"), _malla_sable), Vector3(0.02, -0.6, -0.05), Vector3(0.9, 0, 0))
		Variante.TIRADOR:
			# El rifle coincide con el nodo Arma de la escena, de donde salen los disparos.
			_pieza(torso, Mallas.cache(_clave("rifle"), _malla_rifle), Vector3(0.28, 1.25, -0.35)).scale = Vector3.ONE * 1.4
		Variante.NOBLE:
			var mano := get_node("Torso/BrazoD") as Node3D
			_pieza(mano, Mallas.cache(_clave("espada"), _malla_espada), Vector3(0.02, -0.6, -0.05), Vector3(-0.5, 0, 0))


func _pierna(pivote: Node3D) -> void:
	_pieza(pivote, Mallas.cache(_clave("pierna"), func() -> Mesh: return Mallas.tubo(
		PackedVector3Array([Vector3(0, 0.02, 0), Vector3(0, -0.44, -0.02), Vector3(0, -0.66, 0.0)]),
		PackedFloat32Array([0.09, 0.07, 0.064]), 10, _tela(_pantalon))))
	_pieza(pivote, Mallas.cache(_clave("bota"), func() -> Mesh: return Mallas.unir([
		[Mallas.tubo(PackedVector3Array([Vector3(0, -0.5, 0.0), Vector3(0, -0.66, 0.005), Vector3(0, -0.86, 0.0)]),
			PackedFloat32Array([0.078, 0.074, 0.07]), 10, _cuero(_bota)), Transform3D()],
		[Mallas.tubo(PackedVector3Array([Vector3(0, -0.86, 0.03), Vector3(0, -0.885, -0.06), Vector3(0, -0.89, -0.15)]),
			PackedFloat32Array([0.068, 0.06, 0.04]), 8, _cuero(_bota)), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.081, -0.53), Vector2(0.081, -0.5)]), 12, Vector2.ONE,
			Mallas.material(_ribete)), Transform3D()],
	])))


func _brazo(pivote: Node3D, lado: float) -> void:
	_pieza(pivote, Mallas.cache(_clave("brazo%d" % lado), _malla_brazo.bind(lado)))
	if variante == Variante.NOBLE:
		_pieza(pivote, Mallas.cache(_clave("flecos%d" % lado), _malla_flecos.bind(lado)))
	if variante == Variante.TIRADOR:
		# Postura de apuntar: los dos brazos al frente, sosteniendo el rifle.
		pivote.rotation = Vector3(1.3, 0.0, 0.2 if lado > 0 else -0.45)


func _malla_brazo(lado: float) -> Mesh:
	var codo := Vector3(0.02 * lado, -0.28, 0.02)
	var muneca := Vector3(0.02 * lado, -0.52, -0.03)
	return Mallas.unir([
		[Mallas.tubo(PackedVector3Array([Vector3.ZERO, codo, muneca]),
		PackedFloat32Array([0.062, 0.052, 0.044]), 10, _tela(_abrigo)), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.05, -0.04), Vector2(0.056, 0.0), Vector2(0.056, 0.05), Vector2(0.048, 0.06)]),
		12, Vector2.ONE, Mallas.material(_ribete)), Transform3D(Basis(), muneca + Vector3(0, 0.03, 0))],
		[Mallas.tubo(PackedVector3Array([muneca, muneca + Vector3(0, -0.06, -0.01), muneca + Vector3(0, -0.11, -0.025)]),
		PackedFloat32Array([0.042, 0.04, 0.026]), 8, _cuero(Color(0.05, 0.05, 0.06))), Transform3D()],
		# Hombrera
		[Mallas.torno(PackedVector2Array([Vector2(0.115, -0.02), Vector2(0.11, 0.03), Vector2(0.075, 0.075), Vector2(0.0, 0.09)]),
		8, Vector2(1.0, 0.9), _metal_foto(_oro if variante == Variante.NOBLE else _metal), true),
		Transform3D(Basis(Vector3.BACK, -0.45 * lado), Vector3(0.02 * lado, 0.0, 0))],
	])


## Flecos dorados bajo la hombrera del noble.
func _malla_flecos(lado: float) -> Mesh:
	var partes := []
	for i in 6:
		var a := lerpf(-0.9, 0.9, i / 5.0)
		var base := Vector3(0.1 * lado * cos(a * 0.4) + 0.02 * lado, -0.03, sin(a) * 0.09)
		partes.append([Mallas.tubo(PackedVector3Array([base, base + Vector3(0.01 * lado, -0.12, 0)]),
			PackedFloat32Array([0.012, 0.008]), 5, Mallas.material(_oro, 0.6)), Transform3D()])
	return Mallas.unir(partes)


func _malla_torso() -> Mesh:
	var tela := _tela(_abrigo)
	var partes := [
		[Mallas.torno(PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.17, -0.02), Vector2(0.18, 0.1),
			Vector2(0.2, 0.28), Vector2(0.235, 0.45), Vector2(0.22, 0.54), Vector2(0.12, 0.6), Vector2(0.0, 0.61)]),
			16, Vector2(1.0, 0.62), tela), Transform3D()],
		# Cinturón con hebilla
		[Mallas.torno(PackedVector2Array([Vector2(0.176, -0.01), Vector2(0.186, 0.0), Vector2(0.188, 0.05), Vector2(0.178, 0.06)]),
			16, Vector2(1.0, 0.64), _cuero(Color(0.07, 0.06, 0.06)) if variante != Variante.NOBLE else _metal_foto(_oro)), Transform3D()],
		[Mallas.extruir(PackedVector2Array([Vector2(-0.035, 0.0), Vector2(0.035, 0.0), Vector2(0.035, 0.05), Vector2(-0.035, 0.05)]),
			0.015, Mallas.material(_oro if variante != Variante.TIRADOR else _metal, 0.7)), Transform3D(Basis(), Vector3(0, 0.005, -0.12))],
		# Cuello alto del abrigo
		[Mallas.torno(PackedVector2Array([Vector2(0.095, 0.5), Vector2(0.1, 0.6),
			Vector2(0.125 if variante != Variante.NOBLE else 0.18, 0.645 if variante != Variante.NOBLE else 0.66)]),
			14, Vector2(1.0, 0.9), _tela(_abrigo, true)), Transform3D()],
		[Mallas.tubo(PackedVector3Array([Vector3(0, 0.55, 0), Vector3(0, 0.66, 0)]), PackedFloat32Array([0.055, 0.05]), 8,
			Mallas.material(_piel)), Transform3D()],
	]
	# Ribetes carmesí en el cierre cruzado del pecho
	for lado in [-1.0, 1.0]:
		partes.append([Mallas.tubo(PackedVector3Array([Vector3(0.1 * lado, 0.53, -0.11), Vector3(0.0, 0.33, -0.132),
			Vector3(-0.03 * lado, 0.1, -0.12), Vector3(-0.03 * lado, 0.0, -0.115)]),
			PackedFloat32Array([0.012, 0.012, 0.012, 0.012]), 5, Mallas.material(_ribete)), Transform3D()])
		# Botones
		for i in 3:
			partes.append([Mallas.torno(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.004), Vector2(0.0, 0.01)]), 8,
				Vector2.ONE, Mallas.material(_oro, 0.7)),
				Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.07 * lado, 0.38 - i * 0.12, -0.135))])
	return Mallas.unir(partes)


func _malla_faldon() -> Mesh:
	var largo := 0.85 if variante == Variante.NOBLE else 0.48
	var vuelo := 0.42 if variante == Variante.NOBLE else 0.31
	var perfil := PackedVector2Array([Vector2(0.2, 0.02), Vector2(0.24, -0.15), Vector2(vuelo, -largo + 0.06), Vector2(vuelo + 0.02, -largo)])
	var partes := [
		# Abierto por delante (−Z, a 3/4 de vuelta) para que se vean las piernas.
		[Mallas.torno(perfil, 18, Vector2(1.0, 0.8), _tela(_abrigo, true), false, 0.8, 1.7), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(vuelo + 0.005, -largo + 0.05), Vector2(vuelo + 0.025, -largo)]), 18,
			Vector2(1.0, 0.8), Mallas.material(_oro if variante == Variante.NOBLE else _ribete, 0.3, true), false, 0.8, 1.7), Transform3D()],
	]
	return Mallas.unir(partes)


func _malla_esclavina() -> Mesh:
	return Mallas.torno(PackedVector2Array([Vector2(0.11, 0.62), Vector2(0.24, 0.55), Vector2(0.31, 0.4), Vector2(0.33, 0.28)]),
		18, Vector2(1.0, 0.75), _tela(Color(0.24, 0.24, 0.21), true), false, 0.78, 1.72)


func _malla_cabeza() -> Mesh:
	var piel := _material_piel()
	var sombra := Mallas.material(_piel.darkened(0.45))
	var labio := Mallas.material(Color(0.42, 0.2, 0.24), 0.3)
	var ceja := Mallas.material(_pelo.darkened(0.3))
	var ojo := Mallas.material_brillante(Color(1.0, 0.08, 0.1), 3.0)
	var pupila := Mallas.material(Color(0.05, 0.0, 0.0), 0.8)
	var partes := [
		# Cráneo: más estrecho de lado a lado que de frente a atrás
		[Mallas.torno(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.012), Vector2(0.095, 0.055), Vector2(0.11, 0.12),
			Vector2(0.108, 0.18), Vector2(0.085, 0.23), Vector2(0.04, 0.255), Vector2(0.0, 0.262)]),
			16, Vector2(0.86, 1.0), piel), Transform3D()],
		# Mandíbula y mentón, más angulosos que el cráneo
		[Mallas.torno(PackedVector2Array([Vector2(0.0, -0.004), Vector2(0.028, 0.0), Vector2(0.056, 0.03), Vector2(0.072, 0.07), Vector2(0.0, 0.08)]),
			12, Vector2(0.95, 1.0), piel), Transform3D(Basis(), Vector3(0, 0.008, -0.012))],
		# Nariz recta con punta
		[Mallas.tubo(PackedVector3Array([Vector3(0, 0.155, -0.094), Vector3(0, 0.125, -0.108), Vector3(0, 0.1, -0.113)]),
			PackedFloat32Array([0.008, 0.011, 0.012]), 6, piel), Transform3D()],
		# Boca: labios finos y comisuras hacia abajo
		[Mallas.tubo(PackedVector3Array([Vector3(-0.026, 0.07, -0.088), Vector3(-0.01, 0.074, -0.098), Vector3(0.01, 0.074, -0.098), Vector3(0.026, 0.07, -0.088)]),
			PackedFloat32Array([0.003, 0.005, 0.005, 0.003]), 5, labio), Transform3D()],
		# Colmillos asomando
		[Mallas.tubo(PackedVector3Array([Vector3(-0.014, 0.07, -0.097), Vector3(-0.013, 0.058, -0.096)]), PackedFloat32Array([0.003, 0.0]), 4,
			Mallas.material(Color(0.95, 0.93, 0.88), 0.6)), Transform3D()],
		[Mallas.tubo(PackedVector3Array([Vector3(0.014, 0.07, -0.097), Vector3(0.013, 0.058, -0.096)]), PackedFloat32Array([0.003, 0.0]), 4,
			Mallas.material(Color(0.95, 0.93, 0.88), 0.6)), Transform3D()],
	]
	for lado in [-1.0, 1.0]:
		# Cuenca: hundida y en sombra, como en un rostro cansado y pálido
		partes.append([Mallas.torno(PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.03, 0.0), Vector2(0.0, 0.018)]), 10,
			Vector2(1.0, 0.45), sombra), Transform3D(Basis(Vector3.FORWARD, 0.12 * lado), Vector3(0.036 * lado, 0.143, -0.084))])
		# Ojo rojo que brilla, con pupila rasgada
		partes.append([Mallas.torno(PackedVector2Array([Vector2(0.0, -0.01), Vector2(0.023, 0.0), Vector2(0.0, 0.01)]), 10,
			Vector2(1.0, 0.5), ojo), Transform3D(Basis(Vector3.FORWARD, 0.15 * lado), Vector3(0.037 * lado, 0.144, -0.09))])
		partes.append([Mallas.extruir(PackedVector2Array([Vector2(0.0, -0.007), Vector2(0.0025, 0.0), Vector2(0.0, 0.007), Vector2(-0.0025, 0.0)]), 0.002, pupila),
			Transform3D(Basis(), Vector3(0.037 * lado, 0.144, -0.1))])
		# Ceja inclinada, dura
		partes.append([Mallas.tubo(PackedVector3Array([Vector3(0.016 * lado, 0.158, -0.1), Vector3(0.04 * lado, 0.165, -0.098), Vector3(0.064 * lado, 0.168, -0.086)]),
			PackedFloat32Array([0.005, 0.0055, 0.003]), 5, ceja), Transform3D()])
		# Orejas puntiagudas, con algo de grosor y curva
		partes.append([Mallas.extruir(PackedVector2Array([Vector2(0.0, -0.01), Vector2(0.03, 0.01), Vector2(0.08, 0.055), Vector2(0.025, 0.05), Vector2(0.0, 0.04)]), 0.014, piel),
			Transform3D(Basis(Vector3.UP, -PI / 2 + 0.35 * lado) * Basis.from_scale(Vector3(lado, 1, 1)), Vector3(0.093 * lado, 0.115, 0.01))])
	return Mallas.unir(partes)


## Piel pálida con un poco de dispersión bajo la superficie (la luz atraviesa
## orejas y nariz) y un relieve muy fino.
func _material_piel() -> Material:
	var m := Mallas.material(_piel, 0.35).duplicate() as StandardMaterial3D
	m.normal_scale = 0.12
	m.rim_enabled = false
	m.subsurf_scatter_enabled = true
	m.subsurf_scatter_strength = 0.35
	m.subsurf_scatter_skin_mode = true
	return m


## Pelo hecho de mechones finos que nacen en la coronilla y siguen la forma
## del cráneo: flequillo sobre la frente, laterales por encima de las orejas
## y nuca. El del noble es largo y cae por detrás hasta los hombros.
func _malla_pelo() -> Mesh:
	var mat := Mallas.material(_pelo, 0.25)
	var claro := Mallas.material(_pelo.lightened(0.12), 0.3)
	var noble := variante == Variante.NOBLE
	var partes := [
		# Casquete que tapa el cuero cabelludo entre los mechones
		[Mallas.torno(PackedVector2Array([Vector2(0.118, 0.16), Vector2(0.116, 0.2), Vector2(0.098, 0.236),
			Vector2(0.06, 0.262), Vector2(0.0, 0.27)]), 14, Vector2(0.9, 1.04), mat), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.1, 0.03), Vector2(0.116, 0.1), Vector2(0.12, 0.16), Vector2(0.118, 0.19)]),
			12, Vector2(0.9, 1.04), mat, false, -0.02, 0.52), Transform3D()],
	]
	var azar := RandomNumberGenerator.new()
	azar.seed = 31 + variante
	var cantidad := 80 if noble else 62
	for n in cantidad:
		# Ángulo alrededor de la cabeza: −PI/2 es la frente (−Z), PI/2 la nuca.
		var a := azar.randf() * TAU
		var frente := maxf(0.0, -sin(a))
		var nuca := maxf(0.0, sin(a))
		var fin := lerpf(0.13, 0.19, frente)
		if noble:
			fin = lerpf(fin, -0.2, pow(nuca, 0.7))
			fin = lerpf(fin, 0.19, frente)
		else:
			fin = lerpf(fin, 0.05, nuca)
		fin += azar.randf_range(-0.02, 0.02)
		var inicio := azar.randf_range(0.235, 0.262)
		# El flequillo se peina hacia un lado.
		var giro := azar.randf_range(-0.2, 0.2) + 0.6 * frente
		var puntos := PackedVector3Array()
		var radios := PackedFloat32Array()
		var tramos := 7
		for k in tramos:
			var t := k / float(tramos - 1)
			var y := lerpf(inicio, fin, t)
			var separacion := 0.013 + sin(t * PI) * 0.01 + t * t * 0.008
			puntos.append(_sobre_craneo(a + giro * t, y, separacion))
			radios.append(lerpf(0.017, 0.012, t) if k < tramos - 1 else 0.0)
		partes.append([Mallas.tubo(puntos, radios, 5, claro if n % 5 == 0 else mat), Transform3D()])
	return Mallas.unir(partes)


## Punto a «separacion» de la superficie del cráneo, en el ángulo «a» y a la
## altura «y». Por debajo de la nuca baja recto (pelo largo).
func _sobre_craneo(a: float, y: float, separacion: float) -> Vector3:
	var perfil := [Vector2(0.06, 0.012), Vector2(0.095, 0.055), Vector2(0.11, 0.12), Vector2(0.108, 0.18),
		Vector2(0.085, 0.23), Vector2(0.04, 0.255), Vector2(0.0, 0.262)]
	var r := 0.1
	if y >= perfil[0].y:
		for i in perfil.size() - 1:
			if y <= perfil[i + 1].y:
				r = lerpf(perfil[i].x, perfil[i + 1].x, inverse_lerp(perfil[i].y, perfil[i + 1].y, y))
				break
	# Detrás y por debajo de la mandíbula, el pelo no se mete hacia el cuello.
	if sin(a) > 0.0:
		r = maxf(r, 0.1 * sin(a))
	r += separacion
	return Vector3(cos(a) * r * 0.86, y, sin(a) * r)


func _malla_capucha() -> Mesh:
	var tela := _tela(Color(0.24, 0.24, 0.21), true)
	return Mallas.unir([
		[Mallas.torno(PackedVector2Array([Vector2(0.17, -0.06), Vector2(0.15, 0.02), Vector2(0.155, 0.12),
			Vector2(0.14, 0.22), Vector2(0.09, 0.3), Vector2(0.02, 0.325)]), 16, Vector2(0.95, 1.1), tela, false, 0.83, 1.67), Transform3D()],
		# Bufanda
		[Mallas.torno(PackedVector2Array([Vector2(0.075, -0.07), Vector2(0.095, -0.03), Vector2(0.09, 0.03)]), 14,
			Vector2(1.0, 0.9), Mallas.material(_ribete)), Transform3D()],
		[Mallas.tubo(PackedVector3Array([Vector3(0.03, -0.04, 0.08), Vector3(0.06, -0.14, 0.13), Vector3(0.05, -0.32, 0.17)]),
			PackedFloat32Array([0.035, 0.03, 0.02]), 6, Mallas.material(_ribete), true), Transform3D()],
	])


func _malla_diadema() -> Mesh:
	var oro := Mallas.material(_oro, 0.7)
	return Mallas.unir([
		[Mallas.torno(PackedVector2Array([Vector2(0.124, 0.19), Vector2(0.13, 0.2), Vector2(0.13, 0.215), Vector2(0.124, 0.225)]),
			16, Vector2(0.92, 1.05), oro), Transform3D()],
		[Mallas.extruir(PackedVector2Array([Vector2(-0.025, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 0.07)]), 0.01, oro),
			Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.215, -0.118))],
	])


func _malla_capa() -> Mesh:
	return Mallas.lamina(0.62, 1.62, 8, 10, func(u: float, v: float) -> Vector3:
		var centrado := u - 0.5
		# Envuelve la espalda arriba y se abre y ondula hacia abajo.
		var envolver := (1.0 - v) * 0.5 + 0.2
		var ancho := 1.0 + v * 0.5
		return Vector3(centrado * 0.62 * (ancho - 1.0), 0.0,
			-centrado * centrado * envolver * 1.6 + v * 0.22 + sin(u * TAU * 2.0) * 0.025 * v),
		_tela(_ribete, true))


func _malla_vaina() -> Mesh:
	var negro := Mallas.material(Color(0.07, 0.06, 0.07), 0.4)
	return Mallas.unir([
		[Mallas.tubo(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0, -0.45, 0.02), Vector3(0, -0.78, 0.07)]),
			PackedFloat32Array([0.025, 0.023, 0.016]), 6, negro), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.0, -0.84), Vector2(0.02, -0.78), Vector2(0.027, -0.74)]), 6, Vector2.ONE,
			Mallas.material(_metal, 0.7)), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.0, -0.07), Vector2(0.03, -0.06), Vector2(0.03, -0.03), Vector2(0.0, -0.02)]), 8,
			Vector2(1.0, 0.7), Mallas.material(_metal, 0.7)), Transform3D()],
	])


## Sable curvo de un filo, empuñado: la hoja baja por −Y con el filo hacia
## delante (−Z) y la empuñadura sube por +Y dentro de la mano.
func _malla_sable() -> Mesh:
	var hoja := Mallas.material_foto("metal_placa", Color(1.25, 1.25, 1.3), 14.0, 0.95)
	var perfil := PackedVector2Array()
	var tramos := 10
	# Lomo
	for k in tramos + 1:
		var t := k / float(tramos)
		perfil.append(Vector2(-0.012 + t * t * 0.07, -0.04 - t * 0.74))
	# Filo, de la punta a la guarda, con la hoja estrechándose
	for k in range(tramos - 1, -1, -1):
		var t := k / float(tramos)
		perfil.append(Vector2(-0.012 + t * t * 0.07 + lerpf(0.032, 0.012, t), -0.04 - t * 0.74 + 0.01 * t))
	return Mallas.unir([
		[Mallas.extruir(perfil, 0.007, hoja), Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)],
		# Guarda en forma de óvalo
		[Mallas.torno(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.045, -0.045), Vector2(0.045, -0.032), Vector2(0.0, -0.028)]), 10,
			Vector2(0.7, 1.0), Mallas.material(_metal, 0.7)), Transform3D()],
		# Empuñadura forrada y pomo
		[Mallas.tubo(PackedVector3Array([Vector3(0, -0.03, 0), Vector3(0, 0.06, 0.004), Vector3(0, 0.13, 0.012)]),
			PackedFloat32Array([0.016, 0.017, 0.016]), 6, Mallas.material(_ribete)), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.0, 0.125), Vector2(0.02, 0.135), Vector2(0.0, 0.16)]), 8, Vector2.ONE,
			Mallas.material(_metal, 0.7)), Transform3D(Basis(), Vector3(0, 0, 0.012))],
	])


func _malla_rifle() -> Mesh:
	var metal := Mallas.material(Color(0.16, 0.16, 0.18), 0.6)
	var madera := Mallas.material(Color(0.24, 0.12, 0.09), 0.2)
	return Mallas.unir([
		[Mallas.tubo(PackedVector3Array([Vector3(0, 0.0, 0.05), Vector3(0, 0.0, -0.3)]), PackedFloat32Array([0.016, 0.014]), 8, metal), Transform3D()],
		[Mallas.extruir(PackedVector2Array([Vector2(0.12, 0.02), Vector2(-0.05, 0.03), Vector2(-0.12, 0.0), Vector2(-0.2, -0.02),
			Vector2(-0.34, -0.09), Vector2(-0.36, -0.03), Vector2(-0.12, -0.04), Vector2(0.0, -0.04), Vector2(0.04, -0.09),
			Vector2(0.08, -0.09), Vector2(0.1, -0.03), Vector2(0.12, -0.02)]), 0.045, madera),
			Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, -0.005, 0.1))],
		[Mallas.tubo(PackedVector3Array([Vector3(0, 0.045, 0.08), Vector3(0, 0.045, -0.06)]), PackedFloat32Array([0.017, 0.02]), 8, metal), Transform3D()],
		[Mallas.extruir(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.03, -0.09), Vector2(0.005, -0.09)]), 0.03, metal),
			Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, -0.03, 0.02))],
	])


func _malla_espada() -> Mesh:
	var hoja := Mallas.material(Color(0.78, 0.78, 0.84), 0.9)
	return Mallas.unir([
		[Mallas.extruir(PackedVector2Array([Vector2(-0.025, 0.0), Vector2(0.025, 0.0), Vector2(0.022, -0.9),
			Vector2(0.0, -1.0), Vector2(-0.022, -0.9)]), 0.012, hoja), Transform3D(Basis(), Vector3(0, -0.04, 0))],
		[Mallas.tubo(PackedVector3Array([Vector3(-0.1, -0.03, 0), Vector3(0, -0.045, 0), Vector3(0.1, -0.03, 0)]),
			PackedFloat32Array([0.012, 0.02, 0.012]), 6, Mallas.material(_oro, 0.7)), Transform3D()],
		[Mallas.tubo(PackedVector3Array([Vector3(0, -0.03, 0), Vector3(0, 0.13, 0)]), PackedFloat32Array([0.018, 0.018]), 6,
			Mallas.material(Color(0.06, 0.05, 0.06))), Transform3D()],
		[Mallas.torno(PackedVector2Array([Vector2(0.0, 0.12), Vector2(0.026, 0.14), Vector2(0.0, 0.17)]), 8, Vector2.ONE,
			Mallas.material_brillante(Color(0.9, 0.1, 0.15), 1.5)), Transform3D()],
	])


func _crear_animaciones() -> void:
	var animador := AnimationPlayer.new()
	animador.name = "Animador"
	add_child(animador)
	var libreria := AnimationLibrary.new()
	var tirador := variante == Variante.TIRADOR
	var brazo_i: Vector3 = ($Torso/BrazoI as Node3D).rotation
	var brazo_d: Vector3 = ($Torso/BrazoD as Node3D).rotation
	var paso := 0.48 if variante != Variante.NOBLE else 0.36

	var caminar := _animacion(0.8)
	_pista(caminar, "PiernaI:rotation", [0.0, Vector3(paso, 0, 0), 0.4, Vector3(-paso, 0, 0), 0.8, Vector3(paso, 0, 0)])
	_pista(caminar, "PiernaD:rotation", [0.0, Vector3(-paso, 0, 0), 0.4, Vector3(paso, 0, 0), 0.8, Vector3(-paso, 0, 0)])
	_pista(caminar, "Torso:position", [0.0, Vector3.ZERO, 0.2, Vector3(0, 0.03, 0), 0.4, Vector3.ZERO, 0.6, Vector3(0, 0.03, 0), 0.8, Vector3.ZERO])
	_poses_de_descanso(caminar, ["Torso:rotation", "Torso/Cabeza:rotation"])
	if not tirador:
		_pista(caminar, "Torso/BrazoI:rotation", [0.0, brazo_i + Vector3(-0.35, 0, 0), 0.4, brazo_i + Vector3(0.35, 0, 0), 0.8, brazo_i + Vector3(-0.35, 0, 0)])
		_pista(caminar, "Torso/BrazoD:rotation", [0.0, brazo_d + Vector3(0.35, 0, 0), 0.4, brazo_d + Vector3(-0.35, 0, 0), 0.8, brazo_d + Vector3(0.35, 0, 0)])
	libreria.add_animation("caminar", caminar)

	var reposo := _animacion(2.4)
	_pista(reposo, "Torso:rotation", [0.0, Vector3.ZERO, 1.2, Vector3(0.03, 0, 0), 2.4, Vector3.ZERO])
	_pista(reposo, "Torso/Cabeza:rotation", [0.0, Vector3.ZERO, 0.8, Vector3(0, 0.18, 0), 1.6, Vector3(0.05, -0.12, 0), 2.4, Vector3.ZERO])
	_pista(reposo, "PiernaI:rotation", [0.0, Vector3.ZERO, 2.4, Vector3.ZERO])
	_pista(reposo, "PiernaD:rotation", [0.0, Vector3.ZERO, 2.4, Vector3.ZERO])
	_pista(reposo, "Torso:position", [0.0, Vector3.ZERO, 2.4, Vector3.ZERO])
	_pista(reposo, "Torso/BrazoI:rotation", [0.0, brazo_i, 1.2, brazo_i + Vector3(0, 0, -0.04), 2.4, brazo_i])
	_pista(reposo, "Torso/BrazoD:rotation", [0.0, brazo_d, 1.2, brazo_d + Vector3(0, 0, 0.04), 2.4, brazo_d])
	_poses_de_descanso(reposo, [])
	libreria.add_animation("reposo", reposo)
	if tirador:
		libreria.add_animation("agachado", _animacion_agachado())
	if not tirador:
		_animaciones_de_ataque(libreria, brazo_i, brazo_d)
	animador.add_animation_library("", libreria)
	animador.play("reposo")


## «preparar»: levanta el arma por encima de la cabeza y echa el cuerpo atrás
## (es el aviso para esquivar). «atacar»: tajo hacia abajo con un paso al
## frente. No se repiten: se quedan en la última pose.
func _animaciones_de_ataque(libreria: AnimationLibrary, brazo_i: Vector3, brazo_d: Vector3) -> void:
	var arriba := Vector3(2.75, 0.0, 0.25)
	# El sable del soldado sale hacia delante de la mano; la espada del noble
	# cuelga recta, así que su brazo baja menos para que la hoja quede al frente.
	var abajo := Vector3(1.35, 0.0, 0.05) if variante == Variante.NOBLE else Vector3(0.75, 0.0, 0.05)
	var preparar := _animacion(0.35, false)
	_pista(preparar, "Torso/BrazoD:rotation", [0.0, brazo_d, 0.35, arriba])
	_pista(preparar, "Torso/BrazoI:rotation", [0.0, brazo_i, 0.35, brazo_i + Vector3(0.5, 0, -0.15)])
	_pista(preparar, "Torso:rotation", [0.0, Vector3.ZERO, 0.35, Vector3(0.14, 0.25, 0)])
	_pista(preparar, "Torso/Cabeza:rotation", [0.0, Vector3.ZERO, 0.35, Vector3(-0.1, -0.2, 0)])
	_pista(preparar, "PiernaI:rotation", [0.0, Vector3.ZERO, 0.35, Vector3(0.2, 0, 0)])
	_pista(preparar, "PiernaD:rotation", [0.0, Vector3.ZERO, 0.35, Vector3(-0.15, 0, 0)])
	_pista(preparar, "Torso:position", [0.0, Vector3.ZERO, 0.35, Vector3.ZERO])
	_poses_de_descanso(preparar, [])
	libreria.add_animation("preparar", preparar)

	var atacar := _animacion(0.5, false)
	_pista(atacar, "Torso/BrazoD:rotation", [0.0, arriba, 0.12, abajo, 0.5, abajo + Vector3(-0.15, 0, 0)])
	_pista(atacar, "Torso/BrazoI:rotation", [0.0, brazo_i + Vector3(0.5, 0, -0.15), 0.12, brazo_i + Vector3(-0.4, 0, 0), 0.5, brazo_i])
	_pista(atacar, "Torso:rotation", [0.0, Vector3(0.14, 0.25, 0), 0.12, Vector3(-0.22, -0.2, 0), 0.5, Vector3(-0.1, -0.1, 0)])
	_pista(atacar, "Torso/Cabeza:rotation", [0.0, Vector3(-0.1, -0.2, 0), 0.12, Vector3(0.12, 0.15, 0), 0.5, Vector3.ZERO])
	_pista(atacar, "PiernaI:rotation", [0.0, Vector3(0.2, 0, 0), 0.12, Vector3(0.45, 0, 0), 0.5, Vector3(0.3, 0, 0)])
	_pista(atacar, "PiernaD:rotation", [0.0, Vector3(-0.15, 0, 0), 0.12, Vector3(-0.35, 0, 0), 0.5, Vector3(-0.2, 0, 0)])
	_pista(atacar, "Torso:position", [0.0, Vector3.ZERO, 0.12, Vector3(0, -0.05, -0.04), 0.5, Vector3(0, -0.02, 0)])
	_poses_de_descanso(atacar, [])
	libreria.add_animation("atacar", atacar)


## Pistas fijas en la pose de descanso, para que al pasar de una animación que
## mueve esas partes (tajo, agachado) todo vuelva a su sitio.
func _poses_de_descanso(animacion: Animation, rotaciones: Array) -> void:
	for ruta in rotaciones:
		_pista(animacion, ruta, [0.0, Vector3.ZERO])
	for lado in ["PiernaI", "PiernaD"]:
		var x := -0.11 if lado == "PiernaI" else 0.11
		_pista(animacion, lado + ":position", [0.0, Vector3(x, ALTURA_CADERA, 0)])


## Tirador agachado tras la cobertura: cadera y torso bajan, el torso se
## inclina sobre el rifle, una pierna va adelante y la otra atrás (las piernas
## son de una pieza, así que se abren hasta que el pie toca el suelo).
func _animacion_agachado() -> Animation:
	var a := _animacion(2.0)
	var altura := ALTURA_CADERA - BAJADA_AGACHADO
	var abertura := acos(clampf((altura - 0.06) / 0.86, 0.0, 1.0))
	_pista(a, "Torso:position", [0.0, Vector3(0, -BAJADA_AGACHADO, 0), 1.0, Vector3(0, -BAJADA_AGACHADO + 0.015, 0), 2.0, Vector3(0, -BAJADA_AGACHADO, 0)])
	_pista(a, "Torso:rotation", [0.0, Vector3(-0.25, 0, 0)])
	_pista(a, "Torso/Cabeza:rotation", [0.0, Vector3(0.15, 0, 0), 1.0, Vector3(0.15, 0.2, 0), 2.0, Vector3(0.15, 0, 0)])
	_pista(a, "PiernaI:position", [0.0, Vector3(-0.11, altura, 0)])
	_pista(a, "PiernaD:position", [0.0, Vector3(0.11, altura, 0)])
	_pista(a, "PiernaI:rotation", [0.0, Vector3(abertura, 0, 0)])
	_pista(a, "PiernaD:rotation", [0.0, Vector3(-abertura, 0, 0)])
	return a


static func _animacion(duracion: float, repetir := true) -> Animation:
	var a := Animation.new()
	a.length = duracion
	a.loop_mode = Animation.LOOP_LINEAR if repetir else Animation.LOOP_NONE
	return a


## «claves»: tiempo, valor, tiempo, valor...
static func _pista(animacion: Animation, ruta: String, claves: Array) -> void:
	var pista := animacion.add_track(Animation.TYPE_VALUE)
	animacion.track_set_path(pista, NodePath(ruta))
	animacion.track_set_interpolation_type(pista, Animation.INTERPOLATION_CUBIC)
	for i in range(0, claves.size(), 2):
		animacion.track_insert_key(pista, claves[i], claves[i + 1])
