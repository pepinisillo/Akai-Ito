class_name Mallas
extends RefCounted
## Generación de mallas por código: superficies de revolución (torno), tubos
## que siguen una curva, láminas curvadas, polígonos extruidos y rocas.
##
## Las mallas se guardan en una caché por clave, así que cada forma se genera
## una sola vez aunque aparezcan muchos enemigos iguales.

static var _cache := {}
static var _materiales := {}


## Devuelve la malla guardada con esa clave o la crea con «crear».
static func cache(clave: String, crear: Callable) -> Mesh:
	if not _cache.has(clave):
		_cache[clave] = crear.call()
	return _cache[clave]


## Multiplica los segmentos de tornos y tubos: más alto, más redondo.
const DETALLE := 1.8
## Puntos intermedios que se añaden entre cada par de puntos de un perfil o
## de la curva de un tubo (interpolación Catmull-Rom) para suavizarlos.
const SUBDIVISION := 3

static var _relieve_fino: NoiseTexture2D


## Material realista (PBR). «brillo» va de 0 (mate, como la tela) a 1 (pulido);
## «metalico» de 0 a 1. Lleva un relieve fino de ruido proyectado desde los
## tres ejes, para que la superficie no se vea de plástico liso.
static func material(color: Color, brillo := 0.0, doble_cara := false, metalico := 0.0) -> StandardMaterial3D:
	var clave := "%s|%s|%s|%s" % [color.to_html(), brillo, doble_cara, metalico]
	if not _materiales.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = lerpf(0.92, 0.22, brillo)
		m.metallic = metalico
		m.metallic_specular = 0.5
		m.normal_enabled = true
		m.normal_texture = _relieve()
		m.normal_scale = lerpf(0.6, 0.25, brillo)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 3.0
		m.rim_enabled = brillo < 0.3
		m.rim = 0.15
		m.rim_tint = 0.6
		if doble_cara:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materiales[clave] = m
	return _materiales[clave]


static func _relieve() -> NoiseTexture2D:
	if _relieve_fino == null:
		var ruido := FastNoiseLite.new()
		ruido.seed = 7
		ruido.frequency = 0.06
		ruido.fractal_octaves = 4
		_relieve_fino = NoiseTexture2D.new()
		_relieve_fino.width = 256
		_relieve_fino.height = 256
		_relieve_fino.seamless = true
		_relieve_fino.as_normal_map = true
		_relieve_fino.bump_strength = 6.0
		_relieve_fino.generate_mipmaps = true
		_relieve_fino.noise = ruido
	return _relieve_fino


static var _ruido_ruina: NoiseTexture2D


## Material de ruinas con una textura fotográfica de «res://texturas/<nombre>/»
## (ver shaders/ruina.gdshader). «tamano»: metros por repetición.
static func material_textura(nombre: String, tamano := 2.0, tinte := Color.WHITE, musgo := 0.3,
		suciedad := 0.0, humedad := 0.0) -> ShaderMaterial:
	var clave := "tex|%s|%s|%s|%s|%s|%s" % [nombre, tamano, tinte.to_html(), musgo, suciedad, humedad]
	if not _materiales.has(clave):
		if _ruido_ruina == null:
			var ruido := FastNoiseLite.new()
			ruido.frequency = 0.02
			ruido.fractal_octaves = 4
			_ruido_ruina = NoiseTexture2D.new()
			_ruido_ruina.seamless = true
			_ruido_ruina.generate_mipmaps = true
			_ruido_ruina.noise = ruido
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/ruina.gdshader")
		var base := "res://texturas/%s/%s_" % [nombre, nombre]
		m.set_shader_parameter("textura_color", load(base + "color.jpg"))
		m.set_shader_parameter("textura_normal", load(base + "normal.jpg"))
		m.set_shader_parameter("textura_rugosidad", load(base + "rugosidad.jpg"))
		m.set_shader_parameter("tamano", tamano)
		m.set_shader_parameter("tinte", tinte)
		m.set_shader_parameter("musgo", musgo)
		m.set_shader_parameter("suciedad", suciedad)
		m.set_shader_parameter("humedad", humedad)
		m.set_shader_parameter("ruido", _ruido_ruina)
		_materiales[clave] = m
	return _materiales[clave]


## Material realista con una textura fotográfica de «res://texturas/<nombre>/»
## (color, relieve y rugosidad), proyectada desde los tres ejes del objeto.
## «tinte» multiplica el color; «escala»: repeticiones por metro.
static func material_foto(nombre: String, tinte := Color.WHITE, escala := 4.0, metalico := 0.0,
		doble_cara := false, relieve := 1.0) -> StandardMaterial3D:
	var clave := "foto|%s|%s|%s|%s|%s|%s" % [nombre, tinte.to_html(), escala, metalico, doble_cara, relieve]
	if not _materiales.has(clave):
		var base := "res://texturas/%s/%s_" % [nombre, nombre]
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(base + "color.jpg")
		m.albedo_color = tinte
		m.normal_enabled = true
		m.normal_texture = load(base + "normal.jpg")
		m.normal_scale = relieve
		m.roughness_texture = load(base + "rugosidad.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness = 1.0
		m.metallic = metalico
		m.metallic_specular = 0.5
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 4.0
		m.uv1_scale = Vector3.ONE * escala
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if doble_cara:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materiales[clave] = m
	return _materiales[clave]


## Material que brilla con luz propia (ojos, venas, núcleos).
static func material_brillante(color: Color, energia := 2.0) -> StandardMaterial3D:
	var clave := "brillo|%s|%s" % [color.to_html(), energia]
	if not _materiales.has(clave):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energia
		_materiales[clave] = m
	return _materiales[clave]


## Superficie de revolución alrededor del eje Y.
## «perfil»: puntos (radio, altura) de abajo hacia arriba.
## «escala»: deforma el corte (x, z) para hacerlo elíptico.
## «desde»/«hasta»: fracción de la vuelta (0 a 1) para formas abiertas, como capuchas.
static func torno(perfil: PackedVector2Array, segmentos := 16, escala := Vector2.ONE,
		mat: Material = null, plano := false, desde := 0.0, hasta := 1.0) -> ArrayMesh:
	if not plano:
		perfil = _suavizar_2d(perfil)
		segmentos = int(segmentos * DETALLE)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if plano:
		st.set_smooth_group(0xFFFFFFFF)
	for i in perfil.size() - 1:
		for s in segmentos:
			var a0 := TAU * lerpf(desde, hasta, float(s) / segmentos)
			var a1 := TAU * lerpf(desde, hasta, float(s + 1) / segmentos)
			var p00 := _en_torno(perfil[i], a0, escala)
			var p01 := _en_torno(perfil[i], a1, escala)
			var p10 := _en_torno(perfil[i + 1], a0, escala)
			var p11 := _en_torno(perfil[i + 1], a1, escala)
			_cuadro(st, p00, p10, p11, p01)
	return _terminar(st, mat, plano)


static func _en_torno(p: Vector2, angulo: float, escala: Vector2) -> Vector3:
	return Vector3(cos(angulo) * p.x * escala.x, p.y, sin(angulo) * p.x * escala.y)


## Tubo que pasa por «puntos» con el radio de cada punto. Los extremos se
## cierran. Sirve para brazos, piernas, cuernos, colas y púas (radio final 0).
static func tubo(puntos: PackedVector3Array, radios: PackedFloat32Array, segmentos := 10,
		mat: Material = null, plano := false) -> ArrayMesh:
	if not plano and puntos.size() > 2:
		var suave := _suavizar_3d(puntos, radios)
		puntos = suave[0]
		radios = suave[1]
	if not plano:
		segmentos = int(segmentos * DETALLE)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if plano:
		st.set_smooth_group(0xFFFFFFFF)
	var anillos: Array[PackedVector3Array] = []
	var normal := Vector3.ZERO
	for i in puntos.size():
		var tangente := _tangente(puntos, i)
		if i == 0:
			normal = tangente.cross(Vector3.UP if absf(tangente.y) < 0.95 else Vector3.RIGHT).normalized()
		else:
			# Transporte paralelo: el anillo no se retuerce al seguir la curva.
			normal = (normal - tangente * normal.dot(tangente)).normalized()
		var binormal := tangente.cross(normal)
		var anillo := PackedVector3Array()
		for s in segmentos:
			var a := TAU * s / segmentos
			anillo.append(puntos[i] + (normal * cos(a) + binormal * sin(a)) * radios[i])
		anillos.append(anillo)
	for i in anillos.size() - 1:
		for s in segmentos:
			var t := (s + 1) % segmentos
			_cuadro(st, anillos[i][s], anillos[i][t], anillos[i + 1][t], anillos[i + 1][s])
	# Tapas
	for s in segmentos:
		var t := (s + 1) % segmentos
		_triangulo(st, puntos[0], anillos[0][t], anillos[0][s])
		var u := anillos.size() - 1
		_triangulo(st, puntos[u], anillos[u][s], anillos[u][t])
	return _terminar(st, mat, plano)


static func _catmull(p0: Variant, p1: Variant, p2: Variant, p3: Variant, t: float) -> Variant:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


static func _suavizar_2d(perfil: PackedVector2Array) -> PackedVector2Array:
	var salida := PackedVector2Array()
	var n := perfil.size()
	for i in n - 1:
		var p0 := perfil[maxi(i - 1, 0)]
		var p3 := perfil[mini(i + 2, n - 1)]
		for k in SUBDIVISION:
			var punto: Vector2 = _catmull(p0, perfil[i], perfil[i + 1], p3, float(k) / SUBDIVISION)
			salida.append(Vector2(maxf(punto.x, 0.0), punto.y))
	salida.append(perfil[n - 1])
	return salida


static func _suavizar_3d(puntos: PackedVector3Array, radios: PackedFloat32Array) -> Array:
	var p_salida := PackedVector3Array()
	var r_salida := PackedFloat32Array()
	var n := puntos.size()
	for i in n - 1:
		var p0 := puntos[maxi(i - 1, 0)]
		var p3 := puntos[mini(i + 2, n - 1)]
		for k in SUBDIVISION:
			var t := float(k) / SUBDIVISION
			p_salida.append(_catmull(p0, puntos[i], puntos[i + 1], p3, t))
			r_salida.append(lerpf(radios[i], radios[i + 1], t))
	p_salida.append(puntos[n - 1])
	r_salida.append(radios[n - 1])
	return [p_salida, r_salida]


static func _tangente(puntos: PackedVector3Array, i: int) -> Vector3:
	var a := puntos[maxi(i - 1, 0)]
	var b := puntos[mini(i + 1, puntos.size() - 1)]
	return (b - a).normalized()


## Lámina de «ancho» × «alto» que cuelga hacia −Y desde el borde superior,
## deformada por «forma» (u, v de 0 a 1 → desplazamiento). Para capas y telas;
## se dibuja por las dos caras.
static func lamina(ancho: float, alto: float, columnas: int, filas: int, forma: Callable,
		mat: Material = null) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(c: int, f: int) -> Vector3:
		var u := float(c) / columnas
		var v := float(f) / filas
		return Vector3((u - 0.5) * ancho, -v * alto, 0.0) + forma.call(u, v)
	for f in filas:
		for c in columnas:
			_cuadro(st, p.call(c, f), p.call(c + 1, f), p.call(c + 1, f + 1), p.call(c, f + 1))
	return _terminar(st, mat, false)


## Polígono 2D (plano XY) extruido «grosor» en Z, con caras planas.
## Para hojas de espada, mandíbulas, placas y orejas.
static func extruir(poligono: PackedVector2Array, grosor: float, mat: Material = null) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0xFFFFFFFF)
	# Con el polígono siempre en sentido horario, todas las caras miran hacia fuera.
	if not Geometry2D.is_polygon_clockwise(poligono):
		poligono = poligono.duplicate()
		poligono.reverse()
	var z := grosor * 0.5
	var indices := Geometry2D.triangulate_polygon(poligono)
	for i in range(0, indices.size(), 3):
		var a := poligono[indices[i]]
		var b := poligono[indices[i + 1]]
		var c := poligono[indices[i + 2]]
		_triangulo(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z))
		_triangulo(st, Vector3(a.x, a.y, -z), Vector3(c.x, c.y, -z), Vector3(b.x, b.y, -z))
	for i in poligono.size():
		var a := poligono[i]
		var b := poligono[(i + 1) % poligono.size()]
		_cuadro(st, Vector3(a.x, a.y, z), Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(b.x, b.y, z))
	return _terminar(st, mat, true)


## Roca de caras planas: una esfera deformada con ruido.
static func roca(radio: float, semilla: int, rugosidad := 0.35, aplastar := 0.7,
		mat: Material = null) -> ArrayMesh:
	var esfera := SphereMesh.new()
	esfera.radius = radio
	esfera.height = radio * 2.0
	esfera.radial_segments = 9
	esfera.rings = 5
	var arreglos := esfera.get_mesh_arrays()
	var vertices: PackedVector3Array = arreglos[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arreglos[Mesh.ARRAY_INDEX]
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 1.6 / radio
	var deformar := func(v: Vector3) -> Vector3:
		var r := v * (1.0 + ruido.get_noise_3dv(v) * rugosidad * 2.0)
		return Vector3(r.x, maxf(r.y * aplastar, -radio * 0.15), r.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0xFFFFFFFF)
	for i in range(0, indices.size(), 3):
		st.add_vertex(deformar.call(vertices[indices[i]]))
		st.add_vertex(deformar.call(vertices[indices[i + 1]]))
		st.add_vertex(deformar.call(vertices[indices[i + 2]]))
	st.generate_normals()
	if mat:
		st.set_material(mat)
	return st.commit()


static var _textura_hojas: ImageTexture


## Ramillete de hojas dibujado por código (fondo transparente), para las copas.
static func textura_hojas() -> ImageTexture:
	if _textura_hojas == null:
		var lado := 256
		var imagen := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
		imagen.fill(Color(0, 0, 0, 0))
		var azar := RandomNumberGenerator.new()
		azar.seed = 31
		# Tallos
		for k in 6:
			var desde := Vector2(lado * 0.5, lado * 0.95)
			var hacia := Vector2(azar.randf_range(0.1, 0.9), azar.randf_range(0.1, 0.5)) * lado
			for t in 120:
				var p := desde.lerp(hacia, t / 120.0)
				imagen.set_pixelv(Vector2i(p).clamp(Vector2i.ZERO, Vector2i(lado - 1, lado - 1)), Color(0.22, 0.16, 0.1))
		# Hojas: elipses con nervio central, en tonos de verde distintos
		for k in 70:
			var centro := Vector2(azar.randf_range(0.12, 0.88), azar.randf_range(0.08, 0.85)) * lado
			if centro.distance_to(Vector2(lado * 0.5, lado * 0.5)) > lado * 0.46:
				continue
			var largo := azar.randf_range(16.0, 30.0)
			var ancho := largo * azar.randf_range(0.35, 0.5)
			var angulo := azar.randf() * TAU
			var eje := Vector2(cos(angulo), sin(angulo))
			var tono := Color(0.16, 0.3, 0.1).lerp(Color(0.36, 0.48, 0.18), azar.randf())
			tono = tono.lerp(Color(0.45, 0.32, 0.12), azar.randf() * 0.2 if azar.randf() < 0.2 else 0.0)
			var caja := int(largo) + 1
			for y in range(-caja, caja + 1):
				for x in range(-caja, caja + 1):
					var d := Vector2(x, y)
					var u := d.dot(eje) / largo
					var v := d.dot(eje.orthogonal()) / ancho
					# Forma de hoja: más ancha cerca de la base, en punta al final
					var limite := (1.0 - u * u) * (1.0 - 0.3 * u)
					if absf(u) <= 1.0 and v * v <= limite:
						var px := Vector2i(centro + d)
						if px.x < 0 or px.y < 0 or px.x >= lado or px.y >= lado:
							continue
						var luz := 0.8 + 0.3 * (1.0 - absf(v)) - (0.25 if absf(v) < 0.08 else 0.0)
						imagen.set_pixelv(px, Color(tono.r * luz, tono.g * luz, tono.b * luz, 1.0))
		imagen.generate_mipmaps()
		_textura_hojas = ImageTexture.create_from_image(imagen)
	return _textura_hojas


## Copa de árbol hecha con tarjetas de hojas repartidas en un elipsoide. Cada
## vértice lleva una normal que apunta hacia fuera del centro de la copa: la
## luz sombrea la copa como un volumen y no como tarjetas sueltas.
static func copa(radio: float, semilla: int, tarjetas := 120) -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = textura_hojas()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.8
	mat.backlight_enabled = true
	mat.backlight = Color(0.25, 0.35, 0.1)
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tarjetas:
		var direccion := Vector3(azar.randf_range(-1, 1), azar.randf_range(-0.6, 1), azar.randf_range(-1, 1)).normalized()
		var centro := direccion * radio * pow(azar.randf(), 0.4) * Vector3(1.0, 0.75, 1.0)
		var tamano := radio * azar.randf_range(0.35, 0.55)
		var giro := Basis(Vector3(azar.randf(), azar.randf(), azar.randf()).normalized(), azar.randf() * TAU)
		var esquinas := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		var vertices: Array[Vector3] = []
		var normales: Array[Vector3] = []
		for e: Vector2 in esquinas:
			var v: Vector3 = centro + giro * Vector3(e.x, e.y, 0.0) * tamano * 0.5
			vertices.append(v)
			normales.append((v / Vector3(1.0, 0.75, 1.0)).normalized())
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(normales[k])
			st.set_uv(uvs[k])
			st.add_vertex(vertices[k])
	st.set_material(mat)
	return st.commit()


## Varias mallas en una sola (cada una con su transformación). Menos nodos y
## menos llamadas de dibujo para piezas que no se animan por separado.
static func unir(partes: Array) -> ArrayMesh:
	var malla := ArrayMesh.new()
	for parte: Array in partes:
		var origen: ArrayMesh = parte[0]
		var transformacion: Transform3D = parte[1]
		for s in origen.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(origen, s, transformacion)
			st.set_material(origen.surface_get_material(s))
			st.commit(malla)
	return malla


static func _cuadro(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangulo(st, a, b, c)
	_triangulo(st, a, c, d)


static func _triangulo(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	if a.is_equal_approx(b) or b.is_equal_approx(c) or a.is_equal_approx(c):
		return
	# Godot toma como cara frontal la de vértices en sentido horario.
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


static func _terminar(st: SurfaceTool, mat: Material, plano: bool) -> ArrayMesh:
	if not plano:
		st.index()
	st.generate_normals()
	if mat:
		st.set_material(mat)
	return st.commit()
