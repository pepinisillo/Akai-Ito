class_name Decorado
extends Node3D
## Viste una arena hecha de cajas CSG sin tocar su colisión ni su navegación.
##
## - Cambia el material de cada pieza según su nombre (suelo, pared, columna...)
##   por el material procedural de ruinas.
## - Esparce escombros, losas rotas, papeles, hierba, charcos, enredaderas y
##   cables, todo sin colisión, con MultiMesh para que cueste poco dibujarlo.
## - Cambia los árboles y rocas de CSG (que se vuelven invisibles pero siguen
##   chocando) por modelos generados.
## - Añade polvo flotando en el aire y luces que parpadean.
##
## Todo sale de «semilla»: la misma semilla da siempre el mismo decorado.

const MATERIAL_RUINA := preload("res://shaders/ruina.gdshader")

@export var semilla := 1
@export_enum("estacion", "templo") var tema := "estacion"
@export var geometria: NodePath = ^"../Navegacion/Geometria"
## Luces que parpadean como tubos fluorescentes dañados.
@export var luces_parpadeo: Array[NodePath] = []
## Escombros por metro de pared.
@export var densidad_escombros := 0.9

var _azar := RandomNumberGenerator.new()
var _ruido_textura: NoiseTexture2D
var _cajas: Array[AABB] = []
var _paredes: Array[Dictionary] = []
var _piezas: Array[Dictionary] = []
## Piezas de arquitectura por material: se juntan en una sola superficie cada uno.
var _arq: Dictionary = {}
var _suelo := AABB()
var _altura_suelo := 0.0
var _techo := -1.0
var _luces: Array[OmniLight3D] = []
var _energias: Array[float] = []


func _ready() -> void:
	_azar.seed = semilla
	_ruido_textura = NoiseTexture2D.new()
	_ruido_textura.seamless = true
	_ruido_textura.generate_mipmaps = true
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 0.02
	ruido.fractal_octaves = 4
	_ruido_textura.noise = ruido
	var raiz := get_node_or_null(geometria)
	if raiz == null:
		return
	_clasificar(raiz)
	_arquitectura()
	_escombros()
	_losas_y_papeles()
	_hierba()
	_charcos()
	_enredaderas()
	if tema == "estacion" and _techo > 0.0:
		_cables()
	_polvo()
	for ruta in luces_parpadeo:
		var luz := get_node_or_null(ruta) as OmniLight3D
		if luz:
			_luces.append(luz)
			_energias.append(luz.light_energy)
	set_process(not _luces.is_empty())


func _process(_delta: float) -> void:
	for i in _luces.size():
		# Casi siempre encendida; a ratos, un parpadeo corto.
		var fallo := _azar.randf() < 0.04
		_luces[i].light_energy = _energias[i] * (_azar.randf_range(0.1, 0.4) if fallo else _azar.randf_range(0.92, 1.0))


# --- Materiales -------------------------------------------------------------

func _material(textura: String, tamano := 2.0, tinte := Color.WHITE, musgo := 0.3, suciedad := 0.5,
		humedad := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MATERIAL_RUINA
	var base := "res://texturas/%s/%s_" % [textura, textura]
	m.set_shader_parameter("textura_color", load(base + "color.jpg"))
	m.set_shader_parameter("textura_normal", load(base + "normal.jpg"))
	m.set_shader_parameter("textura_rugosidad", load(base + "rugosidad.jpg"))
	m.set_shader_parameter("tamano", tamano)
	m.set_shader_parameter("tinte", tinte)
	m.set_shader_parameter("musgo", musgo)
	m.set_shader_parameter("suciedad", suciedad)
	m.set_shader_parameter("humedad", humedad)
	m.set_shader_parameter("ruido", _ruido_textura)
	return m


func _categoria(nombre: String) -> String:
	for prefijo in ["Suelo"]:
		if nombre.begins_with(prefijo):
			return "suelo"
	for prefijo in ["Techo", "Tejado"]:
		if nombre.begins_with(prefijo):
			return "techo"
	for prefijo in ["Pared", "Muro", "Tabique", "Templo", "Dintel"]:
		if nombre.begins_with(prefijo):
			return "pared"
	for prefijo in ["Columna", "Pilar", "Puerta"]:
		if nombre.begins_with(prefijo):
			return "columna"
	for prefijo in ["Tronco", "Copa"]:
		if nombre.begins_with(prefijo):
			return "arbol"
	if nombre.begins_with("Roca"):
		return "roca"
	return "objeto"


func _clasificar(raiz: Node) -> void:
	var estacion := tema == "estacion"
	var materiales := {
		"suelo": _material("baldosa_concreto", 2.4, Color(0.9, 0.9, 0.88), 0.05, 0.3, 0.6) if estacion else _material("suelo_bosque", 3.0, Color(0.85, 0.85, 0.85), 0.2, 0.2, 0.25),
		"techo": _material("concreto_suelo", 4.0, Color(0.6, 0.6, 0.62), 0.0, 0.0) if estacion else _material("tejas", 2.0, Color(0.55, 0.45, 0.45), 0.25, 0.0),
		"pared": _material("yeso_musgo", 3.5, Color(0.9, 0.9, 0.88), 0.2, 0.8) if estacion else _material("muro_piedra_musgo", 3.0, Color(0.85, 0.85, 0.85), 0.35, 0.6),
		"columna": _material("concreto_picado", 2.0, Color(0.85, 0.85, 0.85), 0.25, 0.7) if estacion else _material("madera_lacada", 1.5, Color(0.9, 0.55, 0.5), 0.1, 0.5),
	}
	var objeto_estacion := _material("metal_oxidado", 1.6, Color(0.8, 0.85, 0.8), 0.1, 0.4)
	var objeto_templo := _material("concreto_picado", 2.0, Color(0.75, 0.73, 0.7), 0.4, 0.4, 0.3)
	var invisible := StandardMaterial3D.new()
	invisible.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	invisible.albedo_color = Color(0, 0, 0, 0)
	for hijo in raiz.get_children():
		var forma := hijo as CSGShape3D
		if forma == null:
			continue
		var categoria := _categoria(forma.name)
		var caja := _caja_de(forma)
		match categoria:
			"suelo":
				_suelo = caja
				_altura_suelo = caja.end.y
			"techo":
				_techo = caja.position.y if _techo < 0.0 else minf(_techo, caja.position.y)
			"arbol", "roca":
				_cajas.append(caja)
		_piezas.append({"nombre": String(forma.name), "caja": caja, "categoria": categoria})
		if categoria == "pared" or categoria == "columna":
			_paredes.append({"caja": caja, "columna": categoria == "columna"})
		if categoria not in ["suelo", "techo", "arbol", "roca"]:
			_cajas.append(caja)
		# Materiales
		if materiales.has(categoria):
			_poner_material(forma, materiales[categoria])
		elif categoria == "objeto":
			_poner_material(forma, objeto_estacion if estacion else objeto_templo)
		else:
			_poner_material(forma, invisible)
			if categoria == "arbol" and forma is CSGSphere3D:
				_arbol(forma as CSGSphere3D, raiz)
			elif categoria == "roca":
				_roca(caja)


func _material_de(forma: CSGShape3D) -> Material:
	if forma is CSGBox3D:
		return (forma as CSGBox3D).material
	if forma is CSGCylinder3D:
		return (forma as CSGCylinder3D).material
	if forma is CSGSphere3D:
		return (forma as CSGSphere3D).material
	return null


func _poner_material(forma: CSGShape3D, m: Material) -> void:
	if forma is CSGBox3D:
		(forma as CSGBox3D).material = m
	elif forma is CSGCylinder3D:
		(forma as CSGCylinder3D).material = m
	elif forma is CSGSphere3D:
		(forma as CSGSphere3D).material = m


func _caja_de(forma: CSGShape3D) -> AABB:
	var tamano := Vector3.ONE
	if forma is CSGBox3D:
		tamano = (forma as CSGBox3D).size
	elif forma is CSGCylinder3D:
		var c := forma as CSGCylinder3D
		tamano = Vector3(c.radius * 2.0, c.height, c.radius * 2.0)
	elif forma is CSGSphere3D:
		var r := (forma as CSGSphere3D).radius
		tamano = Vector3.ONE * r * 2.0
	return forma.transform * AABB(-tamano * 0.5, tamano)


## El punto está en el suelo y fuera de paredes y objetos.
func _libre(p: Vector3, margen := 0.05) -> bool:
	if not _suelo.grow(-0.3).has_point(Vector3(p.x, _suelo.get_center().y, p.z)):
		return false
	for caja in _cajas:
		if caja.grow(margen).has_point(Vector3(p.x, _altura_suelo + 0.05, p.z)):
			return false
	return true


# --- Piezas sueltas ---------------------------------------------------------

func _multimalla(malla: Mesh, transformaciones: Array[Transform3D], sombra := true) -> void:
	if transformaciones.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = transformaciones.size()
	for i in transformaciones.size():
		mm.set_instance_transform(i, transformaciones[i])
	var instancia := MultiMeshInstance3D.new()
	instancia.multimesh = mm
	instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instancia)


func _transformacion(p: Vector3, escala: float, aplanar := 1.0) -> Transform3D:
	var base := Basis(Vector3.UP, _azar.randf() * TAU)
	base = base * Basis(Vector3.RIGHT, _azar.randf_range(-0.3, 0.3))
	return Transform3D(base.scaled(Vector3(escala, escala * aplanar, escala)), p)


## Puntos repartidos al pie de las paredes y columnas, del lado libre.
func _pie_de_paredes(por_metro: float, alejamiento: Vector2) -> PackedVector3Array:
	var puntos := PackedVector3Array()
	for pared in _paredes:
		var caja: AABB = pared["caja"]
		var esquinas := [
			[Vector3(caja.position.x, 0, caja.position.z), Vector3(caja.end.x, 0, caja.position.z), Vector3(0, 0, -1)],
			[Vector3(caja.position.x, 0, caja.end.z), Vector3(caja.end.x, 0, caja.end.z), Vector3(0, 0, 1)],
			[Vector3(caja.position.x, 0, caja.position.z), Vector3(caja.position.x, 0, caja.end.z), Vector3(-1, 0, 0)],
			[Vector3(caja.end.x, 0, caja.position.z), Vector3(caja.end.x, 0, caja.end.z), Vector3(1, 0, 0)],
		]
		for lado: Array in esquinas:
			var a: Vector3 = lado[0]
			var b: Vector3 = lado[1]
			var fuera: Vector3 = lado[2]
			var cantidad := int(a.distance_to(b) * por_metro)
			for i in cantidad:
				var p := a.lerp(b, _azar.randf()) + fuera * _azar.randf_range(alejamiento.x, alejamiento.y)
				p.y = _altura_suelo
				if _libre(p):
					puntos.append(p)
	return puntos


func _escombros() -> void:
	var piedra := _material("concreto_picado", 0.8, Color(0.8, 0.8, 0.8), 0.15, 0.0)
	var variantes: Array[Mesh] = []
	for i in 4:
		variantes.append(Mallas.cache("escombro_%d" % i, Mallas.roca.bind(1.0, 100 + i, 0.4, 0.6, piedra)))
	var grupos: Array = [[], [], [], []]
	for p in _pie_de_paredes(densidad_escombros, Vector2(0.05, 0.6)):
		grupos[_azar.randi() % 4].append(_transformacion(p, _azar.randf_range(0.06, 0.24), 0.8))
	# Montones grandes en algunos rincones
	var pies := _pie_de_paredes(0.08, Vector2(0.3, 0.9))
	for centro in pies:
		for k in _azar.randi_range(6, 14):
			var d := Vector3(_azar.randf_range(-0.8, 0.8), 0, _azar.randf_range(-0.8, 0.8))
			var p := centro + d
			if _libre(p):
				var alto := (1.0 - d.length() / 1.2) * 0.3
				grupos[_azar.randi() % 4].append(_transformacion(p + Vector3(0, maxf(alto, 0.0) * 0.5, 0), _azar.randf_range(0.15, 0.4), 0.7))
	for i in 4:
		var lista: Array[Transform3D] = []
		lista.assign(grupos[i])
		_multimalla(variantes[i], lista)


func _losas_y_papeles() -> void:
	var losa := Mallas.cache("losa", func() -> Mesh:
		var m := Mallas.extruir(PackedVector2Array([Vector2(-0.5, -0.4), Vector2(0.3, -0.5), Vector2(0.55, 0.1),
			Vector2(0.1, 0.5), Vector2(-0.45, 0.3)]), 0.12, _material("concreto_picado", 1.0, Color(0.8, 0.8, 0.8), 0.1, 0.0))
		return Mallas.unir([[m, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)]]))
	var papel := Mallas.cache("papel", func() -> Mesh:
		var caja := BoxMesh.new()
		caja.size = Vector3(0.21, 0.004, 0.29)
		caja.material = Mallas.material(Color(0.78, 0.75, 0.66))
		return caja)
	var losas: Array[Transform3D] = []
	var papeles: Array[Transform3D] = []
	var area := _suelo.size.x * _suelo.size.z
	for i in int(area * 0.05):
		var p := _punto_en_suelo()
		if _libre(p, 0.3):
			var t := _transformacion(p + Vector3(0, 0.03, 0), _azar.randf_range(0.3, 0.9), 0.5)
			losas.append(t)
	if tema == "estacion":
		for i in int(area * 0.06):
			var p := _punto_en_suelo()
			if _libre(p):
				papeles.append(Transform3D(Basis(Vector3.UP, _azar.randf() * TAU), p + Vector3(0, 0.003, 0)))
	_multimalla(losa, losas)
	_multimalla(papel, papeles, false)


func _punto_en_suelo() -> Vector3:
	return Vector3(_azar.randf_range(_suelo.position.x, _suelo.end.x), _altura_suelo,
		_azar.randf_range(_suelo.position.z, _suelo.end.z))


func _hierba() -> void:
	var verde := Color(0.3, 0.38, 0.22) if tema == "estacion" else Color(0.26, 0.36, 0.2)
	var mata := Mallas.cache("mata_%s" % tema, func() -> Mesh:
		var hojas := []
		var r := RandomNumberGenerator.new()
		r.seed = 9
		for i in 9:
			var a := r.randf() * TAU
			var inclinacion := r.randf_range(0.15, 0.45)
			var alto := r.randf_range(0.18, 0.38)
			var base := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.06)
			var punta := base + Vector3(cos(a) * inclinacion * alto, alto, sin(a) * inclinacion * alto)
			hojas.append([Mallas.tubo(PackedVector3Array([base, base.lerp(punta, 0.5) + Vector3(0, 0.02, 0), punta]),
				PackedFloat32Array([0.016, 0.01, 0.0]), 4, Mallas.material(verde.lightened(r.randf() * 0.15))), Transform3D()])
		return Mallas.unir(hojas))
	var matas: Array[Transform3D] = []
	for p in _pie_de_paredes(0.5 if tema == "estacion" else 0.9, Vector2(0.0, 0.3)):
		matas.append(_transformacion(p, _azar.randf_range(0.7, 1.5)))
	var sueltas := int(_suelo.size.x * _suelo.size.z * (0.02 if tema == "estacion" else 0.12))
	for i in sueltas:
		var p := _punto_en_suelo()
		if _libre(p):
			matas.append(_transformacion(p, _azar.randf_range(0.6, 1.6)))
	_multimalla(mata, matas, false)


func _charcos() -> void:
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color(0.08, 0.09, 0.11)
	agua.roughness = 0.05
	agua.metallic = 0.6
	agua.metallic_specular = 1.0
	var disco := Mallas.cache("charco", func() -> Mesh:
		var perfil := PackedVector2Array()
		perfil.append(Vector2(0.0, 0.006))
		perfil.append(Vector2(1.0, 0.006))
		perfil.append(Vector2(1.04, 0.0))
		return Mallas.torno(perfil, 14, Vector2.ONE, agua))
	var charcos: Array[Transform3D] = []
	for i in 6 if tema == "estacion" else 10:
		var p := _punto_en_suelo()
		if _libre(p, 0.6):
			var r := _azar.randf_range(0.4, 1.3)
			charcos.append(Transform3D(Basis(Vector3.UP, _azar.randf() * TAU).scaled(Vector3(r, 1, r * _azar.randf_range(0.5, 0.9))), p))
	_multimalla(disco, charcos, false)


# --- Enredaderas y cables ---------------------------------------------------

func _enredaderas() -> void:
	var hoja_mat := Mallas.material(Color(0.22, 0.33, 0.18), 0.0, true)
	var tallo_mat := Mallas.material(Color(0.2, 0.17, 0.12))
	var variantes: Array[Mesh] = []
	for v in 5:
		variantes.append(Mallas.cache("enredadera_%d" % v, func() -> Mesh:
			var r := RandomNumberGenerator.new()
			r.seed = 40 + v
			var largo := r.randf_range(1.4, 3.6)
			var puntos := PackedVector3Array()
			var radios := PackedFloat32Array()
			var tramos := 10
			for k in tramos + 1:
				var t := float(k) / tramos
				puntos.append(Vector3(sin(t * 5.0 + v) * 0.12, -t * largo, 0.05 + sin(t * 3.0) * 0.03))
				radios.append(lerpf(0.025, 0.008, t))
			var partes := [[Mallas.tubo(puntos, radios, 5, tallo_mat), Transform3D()]]
			var hoja := Mallas.extruir(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.05), Vector2(0.0, 0.14), Vector2(-0.05, 0.05)]), 0.004, hoja_mat)
			for k in 26:
				var t := r.randf()
				var i := int(t * tramos)
				var p := puntos[i].lerp(puntos[mini(i + 1, tramos)], fmod(t * tramos, 1.0))
				var giro := Basis(Vector3.BACK, r.randf_range(-2.6, 2.6)) * Basis(Vector3.RIGHT, r.randf_range(-0.6, 0.2))
				partes.append([hoja, Transform3D(giro.scaled(Vector3.ONE * r.randf_range(0.8, 1.5)), p)])
			return Mallas.unir(partes)))
	for pared in _paredes:
		var caja: AABB = pared["caja"]
		if caja.size.y < 2.0:
			continue
		var cantidad := int(maxf(caja.size.x, caja.size.z) * (0.25 if tema == "estacion" else 0.4)) + 1
		for i in cantidad:
			var lado := _azar.randi() % 4
			var t := _azar.randf()
			var arriba := minf(caja.end.y, _techo if _techo > 0.0 else caja.end.y) - 0.05
			var p := Vector3.ZERO
			var mirada := Vector3.ZERO
			match lado:
				0:
					p = Vector3(lerpf(caja.position.x, caja.end.x, t), arriba, caja.position.z)
					mirada = Vector3(0, 0, -1)
				1:
					p = Vector3(lerpf(caja.position.x, caja.end.x, t), arriba, caja.end.z)
					mirada = Vector3(0, 0, 1)
				2:
					p = Vector3(caja.position.x, arriba, lerpf(caja.position.z, caja.end.z, t))
					mirada = Vector3(-1, 0, 0)
				3:
					p = Vector3(caja.end.x, arriba, lerpf(caja.position.z, caja.end.z, t))
					mirada = Vector3(1, 0, 0)
			if not _libre(Vector3(p.x, _altura_suelo, p.z) + mirada * 0.3, 0.0):
				continue
			var m := MeshInstance3D.new()
			m.mesh = variantes[_azar.randi() % variantes.size()]
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			# La lámina de la enredadera mira hacia +Z: se gira hacia fuera de la pared.
			m.global_transform = Transform3D(Basis.looking_at(-mirada), p)


func _cables() -> void:
	var negro := Mallas.material(Color(0.05, 0.05, 0.05), 0.3)
	for i in 8:
		var a := _punto_en_suelo()
		var b := a + Vector3(_azar.randf_range(-4, 4), 0, _azar.randf_range(-6, 6))
		a.y = _techo - 0.02
		b.y = _techo - 0.02
		var caida := _azar.randf_range(0.6, 1.8)
		var puntos := PackedVector3Array()
		var radios := PackedFloat32Array()
		for k in 13:
			var t := k / 12.0
			# Catenaria aproximada con una parábola
			puntos.append(a.lerp(b, t) - Vector3(0, caida * 4.0 * t * (1.0 - t), 0))
			radios.append(0.018)
		var m := MeshInstance3D.new()
		m.mesh = Mallas.tubo(puntos, radios, 5, negro)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


# --- Árboles y rocas que reemplazan a los CSG -------------------------------

func _arbol(copa: CSGSphere3D, raiz: Node) -> void:
	var centro := copa.position
	var radio := copa.radius
	var base := Vector3(centro.x, _altura_suelo, centro.z)
	var tronco_radio := 0.25
	for hijo in raiz.get_children():
		if hijo is CSGCylinder3D and Vector2(hijo.position.x - centro.x, hijo.position.z - centro.z).length() < 0.5:
			tronco_radio = (hijo as CSGCylinder3D).radius
	var corteza := _material("corteza", 1.2, Color(0.8, 0.75, 0.72), 0.3, 0.0)
	var partes := []
	var curva := Vector3(_azar.randf_range(-0.3, 0.3), 0, _azar.randf_range(-0.3, 0.3))
	var cima := centro - Vector3(0, radio * 0.3, 0)
	partes.append([Mallas.tubo(PackedVector3Array([base - Vector3(0, 0.2, 0), base.lerp(cima, 0.5) + curva, cima]) ,
		PackedFloat32Array([tronco_radio * 1.3, tronco_radio, tronco_radio * 0.6]), 9, corteza), Transform3D()])
	# Raíces
	for k in 4:
		var a := TAU * k / 4.0 + _azar.randf()
		var fuera := Vector3(cos(a), 0, sin(a))
		partes.append([Mallas.tubo(PackedVector3Array([base + Vector3(0, 0.35, 0), base + fuera * tronco_radio * 2.2 + Vector3(0, 0.05, 0),
			base + fuera * tronco_radio * 3.2 - Vector3(0, 0.1, 0)]), PackedFloat32Array([tronco_radio * 0.5, tronco_radio * 0.3, 0.0]), 6, corteza), Transform3D()])
	# Ramas hacia la copa
	for k in 5:
		var a := TAU * k / 5.0 + _azar.randf()
		var desde := base.lerp(cima, _azar.randf_range(0.55, 0.85)) + curva * 0.5
		var hasta := centro + Vector3(cos(a), _azar.randf_range(-0.1, 0.4), sin(a)) * radio * 0.7
		partes.append([Mallas.tubo(PackedVector3Array([desde, desde.lerp(hasta, 0.5) + Vector3(0, 0.3, 0), hasta]),
			PackedFloat32Array([tronco_radio * 0.45, tronco_radio * 0.3, 0.02]), 6, corteza), Transform3D()])
	# Ramitas que se meten en la copa
	for k in 10:
		var a := _azar.randf() * TAU
		var desde := centro + Vector3(cos(a), _azar.randf_range(-0.3, 0.2), sin(a)) * radio * 0.35
		var hasta := desde + Vector3(cos(a), _azar.randf_range(0.0, 0.5), sin(a)) * radio * 0.5
		partes.append([Mallas.tubo(PackedVector3Array([desde, hasta]), PackedFloat32Array([tronco_radio * 0.18, 0.01]), 4, corteza), Transform3D()])
	# Follaje: copa principal y dos masas menores para romper la silueta
	partes.append([Mallas.copa(radio * 0.95, _azar.randi(), 150), Transform3D(Basis(), centro)])
	for k in 2:
		var a := _azar.randf() * TAU
		var p := centro + Vector3(cos(a), _azar.randf_range(-0.4, 0.1), sin(a)) * radio * 0.6
		partes.append([Mallas.copa(radio * 0.55, _azar.randi(), 60), Transform3D(Basis(), p)])
	var m := MeshInstance3D.new()
	m.mesh = Mallas.unir(partes)
	add_child(m)


func _roca(caja: AABB) -> void:
	var piedra := _material("roca_musgo", 1.5, Color(0.85, 0.85, 0.85), 0.4, 0.0)
	var partes := []
	var tamano := caja.size
	var radio := maxf(tamano.x, tamano.z) * 0.5
	partes.append([Mallas.roca(radio * 1.05, _azar.randi(), 0.3, 1.0, piedra),
		Transform3D(Basis.from_scale(Vector3(tamano.x / (radio * 2.0), tamano.y / (radio * 1.6), tamano.z / (radio * 2.0))),
		Vector3(caja.get_center().x, _altura_suelo + tamano.y * 0.4, caja.get_center().z))])
	for k in 3:
		var p := caja.get_center() + Vector3(_azar.randf_range(-1, 1) * tamano.x * 0.6, 0, _azar.randf_range(-1, 1) * tamano.z * 0.6)
		partes.append([Mallas.roca(radio * _azar.randf_range(0.2, 0.4), _azar.randi(), 0.35, 0.7, piedra),
			Transform3D(Basis(), Vector3(p.x, _altura_suelo, p.z))])
	var m := MeshInstance3D.new()
	m.mesh = Mallas.unir(partes)
	add_child(m)


# --- Arquitectura -----------------------------------------------------------
# Detalles que se pegan a las cajas de CSG, sin colisión: molduras, pilastras,
# armazones de madera, tejados y remates. Cada material se junta en una sola
# superficie para que cueste una llamada de dibujo.

func _arquitectura() -> void:
	var estacion := tema == "estacion"
	var m := {
		"azulejo": _material("baldosa_concreto", 0.8, Color(0.78, 0.85, 0.82), 0.0, 0.9),
		"remate": _material("concreto_picado", 1.5, Color(0.8, 0.8, 0.78), 0.1, 0.5),
		"franja": _material("yeso_musgo", 2.0, Color(0.62, 0.22, 0.18), 0.0, 0.6),
		"pilastra": _material("concreto_picado", 2.0, Color(0.88, 0.88, 0.86), 0.15, 0.7),
	} if estacion else {
		"piedra": _material("muro_piedra_musgo", 1.2, Color(0.7, 0.7, 0.68), 0.4, 0.5),
		"madera": _material("madera_lacada", 1.5, Color(0.9, 0.55, 0.5), 0.05, 0.5),
		"oscura": _material("madera_lacada", 1.5, Color(0.2, 0.18, 0.18), 0.0, 0.3),
		"tejas": _material("tejas", 1.0, Color(0.42, 0.4, 0.42), 0.3, 0.0),
		"yeso": _material("yeso_musgo", 3.0, Color(1.0, 0.97, 0.92), 0.1, 0.7),
	}
	for pieza in _piezas:
		var caja: AABB = pieza["caja"]
		var nombre: String = pieza["nombre"]
		var vertical := caja.size.y >= maxf(caja.size.x, caja.size.z)
		match pieza["categoria"]:
			"pared":
				if estacion:
					_molduras_estacion(caja, m)
				elif nombre.begins_with("Templo"):
					_armazon_templo(caja, m)
				else:
					_muro_con_tejadillo(caja, m)
			"columna":
				if vertical:
					_pie_y_capitel(caja, nombre, m, estacion)
				elif nombre.begins_with("PuertaVigaAlta"):
					_remate_puerta(caja, m)
			"techo":
				if not estacion:
					_tejado_templo(caja, m)
	for material: Material in _arq:
		var st := SurfaceTool.new()
		for parte: Array in _arq[material]:
			st.append_from(parte[0], 0, parte[1])
		st.set_material(material)
		var instancia := MeshInstance3D.new()
		instancia.mesh = st.commit()
		add_child(instancia)
	_arq.clear()


func _parte(material: Material, malla: Mesh, transformacion: Transform3D) -> void:
	if not _arq.has(material):
		_arq[material] = []
	_arq[material].append([malla, transformacion])


## Caja de un metro que se escala a cada tamaño (el material es triplanar,
## así que la escala no estira la textura).
func _bloque(material: Material, centro: Vector3, tamano: Vector3) -> void:
	var cubo := Mallas.cache("cubo_unidad", func() -> Mesh:
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
		return malla)
	_parte(material, cubo, Transform3D(Basis.from_scale(tamano), centro))


## Caras verticales de una caja que dan al interior de la arena.
func _caras(caja: AABB) -> Array[Dictionary]:
	var c := caja.get_center()
	var caras: Array[Dictionary] = []
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var eje := Vector3(absf(d.z), 0.0, absf(d.x))
		var largo := absf(eje.dot(caja.size))
		if largo < 1.5:
			continue
		var centro := Vector3(c.x, caja.position.y, c.z) + d * absf(d.dot(caja.size)) * 0.5
		var prueba := centro + d * 0.6
		if not _suelo.has_point(Vector3(prueba.x, _suelo.get_center().y, prueba.z)):
			continue
		caras.append({"centro": centro, "normal": d, "eje": eje, "largo": largo, "alto": caja.size.y})
	return caras


## Bloque pegado a una cara: «salida» es cuánto sobresale, «altura» la de su
## centro desde el pie de la caja y «desplazamiento» la posición a lo largo.
func _en_cara(cara: Dictionary, material: Material, largo: float, alto: float, salida: float,
		altura: float, desplazamiento := 0.0) -> void:
	var n: Vector3 = cara["normal"]
	var e: Vector3 = cara["eje"]
	var tamano := e * largo + Vector3.UP * alto + Vector3(absf(n.x), 0.0, absf(n.z)) * salida
	_bloque(material, cara["centro"] + n * salida * 0.5 + e * desplazamiento + Vector3.UP * altura, tamano)


## Andén: zócalo de azulejo con remate, franja de color, cornisa bajo el techo
## y pilastras repartidas en los muros largos.
func _molduras_estacion(caja: AABB, m: Dictionary) -> void:
	var al_suelo := caja.position.y <= _altura_suelo + 0.1
	for cara in _caras(caja):
		var l: float = cara["largo"]
		var h: float = cara["alto"]
		if al_suelo:
			_en_cara(cara, m["azulejo"], l, 1.2, 0.03, 0.6)
			_en_cara(cara, m["remate"], l, 0.08, 0.07, 1.24)
			if h > 3.0:
				_en_cara(cara, m["franja"], l, 0.28, 0.025, 2.3)
		if h >= 4.0:
			_en_cara(cara, m["remate"], l, 0.32, 0.12, h - 0.16)
			_en_cara(cara, m["remate"], l, 0.1, 0.2, h - 0.05)
		if al_suelo and l >= 6.0:
			var tramos := int(l / 4.0)
			for i in range(1, tramos):
				var x := -l * 0.5 + l * i / tramos
				_en_cara(cara, m["pilastra"], 0.6, h, 0.14, h * 0.5, x)
				_en_cara(cara, m["pilastra"], 0.8, 0.4, 0.2, 0.2, x)
				_en_cara(cara, m["pilastra"], 0.8, 0.25, 0.22, h - 0.55, x)


## Muro del recinto del templo: base de piedra, viga de madera y tejadillo a
## dos aguas a lo largo del muro, con su cumbrera.
func _muro_con_tejadillo(caja: AABB, m: Dictionary) -> void:
	for cara in _caras(caja):
		_en_cara(cara, m["piedra"], cara["largo"], 0.55, 0.1, 0.275)
		_en_cara(cara, m["madera"], cara["largo"], 0.14, 0.05, caja.size.y - 0.28)
	var a_lo_largo_x := caja.size.x >= caja.size.z
	var largo := maxf(caja.size.x, caja.size.z)
	var medio := minf(caja.size.x, caja.size.z) * 0.5 + 0.45
	var perfil := PackedVector2Array([Vector2(-medio, 0.0), Vector2(-medio - 0.05, 0.08), Vector2(-0.12, 0.42),
		Vector2(0.12, 0.42), Vector2(medio + 0.05, 0.08), Vector2(medio, 0.0)])
	# extruir() saca el perfil a lo largo de Z; se gira para los muros que van en X.
	var giro := Basis(Vector3.UP, PI / 2) if a_lo_largo_x else Basis()
	var tope := Vector3(caja.get_center().x, caja.end.y, caja.get_center().z)
	_parte(m["tejas"], Mallas.extruir(perfil, largo + 0.3), Transform3D(giro, tope))
	var cumbrera := Vector3(largo + 0.4, 0.16, 0.24) if a_lo_largo_x else Vector3(0.24, 0.16, largo + 0.4)
	_bloque(m["oscura"], tope + Vector3.UP * 0.46, cumbrera)


## Muros del edificio del templo: zócalo de piedra, enlucido blanco y postes
## y travesaños de madera lacada encima.
func _armazon_templo(caja: AABB, m: Dictionary) -> void:
	for cara in _caras(caja):
		var l: float = cara["largo"]
		var h: float = cara["alto"]
		_en_cara(cara, m["piedra"], l, 0.4, 0.08, 0.2)
		_en_cara(cara, m["yeso"], l, h - 0.4, 0.03, 0.4 + (h - 0.4) * 0.5)
		for y in [0.55, h * 0.55, h - 0.25]:
			_en_cara(cara, m["madera"], l, 0.22, 0.07, y)
		var postes := maxi(1, int(l / 2.2))
		for i in postes + 1:
			var x := clampf(-l * 0.5 + l * i / postes, -l * 0.5 + 0.12, l * 0.5 - 0.12)
			_en_cara(cara, m["madera"], 0.24, h, 0.1, h * 0.5, x)


## Basa y capitel de columnas y pilares. En el templo: piedra de apoyo y
## ménsulas de madera; en la puerta, calzas negras.
func _pie_y_capitel(caja: AABB, nombre: String, m: Dictionary, estacion: bool) -> void:
	var c := caja.get_center()
	var pie := Vector3(c.x, caja.position.y, c.z)
	var tope := Vector3(c.x, caja.end.y, c.z)
	var ancho := maxf(caja.size.x, caja.size.z)
	if estacion:
		_bloque(m["pilastra"], pie + Vector3.UP * 0.175, Vector3(ancho + 0.3, 0.35, ancho + 0.3))
		_bloque(m["remate"], pie + Vector3.UP * 1.0, Vector3(ancho + 0.06, 1.2, ancho + 0.06))
		if caja.size.y >= 2.5:
			_bloque(m["pilastra"], tope - Vector3.UP * 0.1, Vector3(ancho + 0.3, 0.2, ancho + 0.3))
			_bloque(m["pilastra"], tope - Vector3.UP * 0.3, Vector3(ancho + 0.15, 0.2, ancho + 0.15))
	elif nombre.begins_with("Puerta"):
		_bloque(m["oscura"], pie + Vector3.UP * 0.25, Vector3(ancho + 0.25, 0.5, ancho + 0.25))
	else:
		_bloque(m["piedra"], pie + Vector3.UP * 0.12, Vector3(ancho + 0.4, 0.24, ancho + 0.4))
		_bloque(m["madera"], tope - Vector3.UP * 0.15, Vector3(ancho + 0.3, 0.3, ancho + 0.3))
		_bloque(m["madera"], tope - Vector3.UP * 0.38, Vector3(ancho + 0.12, 0.16, ancho + 0.12))


## Viga superior de la puerta: travesaño negro curvado con las puntas hacia
## arriba y una placa entre las dos vigas.
func _remate_puerta(caja: AABB, m: Dictionary) -> void:
	var c := caja.get_center()
	var y := caja.end.y + 0.12
	var l := caja.size.x * 0.5 + 0.7
	var puntos := PackedVector3Array()
	var radios := PackedFloat32Array()
	for i in 9:
		var t := lerpf(-1.0, 1.0, i / 8.0)
		puntos.append(Vector3(c.x + t * l, y + pow(absf(t), 3.0) * 0.4, c.z))
		radios.append(0.2 if absf(t) < 0.99 else 0.14)
	_parte(m["oscura"], Mallas.tubo(puntos, radios, 8), Transform3D())
	_bloque(m["oscura"], Vector3(c.x, caja.position.y - 0.4, c.z), Vector3(0.6, 0.7, 0.2))


## Tejado del templo sobre la losa de CSG: cubierta a cuatro aguas con perfil
## cóncavo y aleros levantados, remate en la punta, vigas alrededor y canes
## bajo el alero.
func _tejado_templo(caja: AABB, m: Dictionary) -> void:
	var c := caja.get_center()
	var medio := Vector2(caja.size.x * 0.5 + 1.5, caja.size.z * 0.5 + 1.5)
	# Torno de 4 lados girado 45°: las esquinas quedan en las diagonales y la
	# escala lo estira en rectángulo.
	var perfil := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.93, 0.0), Vector2(1.0, 0.22), Vector2(0.98, 0.32),
		Vector2(0.8, 0.46), Vector2(0.6, 0.8), Vector2(0.4, 1.35), Vector2(0.2, 2.0), Vector2(0.0, 2.6)])
	var escala := medio / cos(PI / 4)
	var cubierta := Mallas.torno(perfil, 4, escala, null, true, 0.125, 1.125)
	_parte(m["tejas"], cubierta, Transform3D(Basis(), Vector3(c.x, caja.end.y, c.z)))
	var remate := Mallas.torno(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.35, 0.0), Vector2(0.3, 0.25),
		Vector2(0.18, 0.35), Vector2(0.28, 0.6), Vector2(0.12, 0.95), Vector2(0.0, 1.1)]), 10, Vector2.ONE)
	_parte(m["oscura"], remate, Transform3D(Basis(), Vector3(c.x, caja.end.y + 2.45, c.z)))
	# Vigas sobre los muros y pilares
	var y := caja.position.y - 0.18
	var dentro := Vector2(caja.size.x * 0.5 - 1.45, caja.size.z * 0.5 - 1.45)
	for s in [-1.0, 1.0]:
		_bloque(m["madera"], Vector3(c.x, y, c.z + s * dentro.y), Vector3(dentro.x * 2.0 + 0.3, 0.36, 0.3))
		_bloque(m["madera"], Vector3(c.x + s * dentro.x, y, c.z), Vector3(0.3, 0.36, dentro.y * 2.0 + 0.3))
	# Canes: maderos que asoman bajo el alero
	var yc := caja.position.y - 0.06
	var x := -caja.size.x * 0.5 + 0.3
	while x < caja.size.x * 0.5 - 0.2:
		for s in [-1.0, 1.0]:
			_bloque(m["madera"], Vector3(c.x + x, yc, c.z + s * (caja.size.z * 0.5 - 0.65)), Vector3(0.1, 0.12, 1.4))
		x += 0.42
	var z := -caja.size.z * 0.5 + 1.4
	while z < caja.size.z * 0.5 - 1.3:
		for s in [-1.0, 1.0]:
			_bloque(m["madera"], Vector3(c.x + s * (caja.size.x * 0.5 - 0.65), yc, c.z + z), Vector3(1.4, 0.12, 0.1))
		z += 0.42


# --- Polvo -----------------------------------------------------------------

func _polvo() -> void:
	var particulas := GPUParticles3D.new()
	particulas.amount = 160 if tema == "estacion" else 220
	particulas.lifetime = 9.0
	particulas.preprocess = 9.0
	var proceso := ParticleProcessMaterial.new()
	proceso.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	var alto := (_techo if _techo > 0.0 else _altura_suelo + 6.0) - _altura_suelo
	proceso.emission_box_extents = Vector3(_suelo.size.x * 0.5, alto * 0.5, _suelo.size.z * 0.5)
	proceso.gravity = Vector3(0, -0.02, 0)
	proceso.initial_velocity_min = 0.02
	proceso.initial_velocity_max = 0.12
	proceso.direction = Vector3(1, 0.2, 0.3)
	proceso.spread = 180.0
	proceso.turbulence_enabled = true
	proceso.turbulence_noise_strength = 0.4
	proceso.scale_min = 0.5
	proceso.scale_max = 1.4
	particulas.process_material = proceso
	var mota := QuadMesh.new()
	mota.size = Vector2(0.025, 0.025)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(0.9, 0.85, 0.75, 0.5) if tema == "estacion" else Color(1.0, 0.55, 0.45, 0.55)
	mota.material = mat
	particulas.draw_pass_1 = mota
	particulas.visibility_aabb = AABB(-proceso.emission_box_extents * 1.2, proceso.emission_box_extents * 2.4)
	particulas.position = Vector3(_suelo.get_center().x, _altura_suelo + alto * 0.5, _suelo.get_center().z)
	particulas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particulas)
