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


## Material con sombreado de cómic (luz en bandas y brillo duro).
static func material(color: Color, brillo := 0.0, doble_cara := false) -> StandardMaterial3D:
	var clave := "%s|%s|%s" % [color.to_html(), brillo, doble_cara]
	if not _materiales.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_TOON
		m.roughness = 1.0 - brillo
		m.metallic_specular = 0.2 + brillo * 0.6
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
