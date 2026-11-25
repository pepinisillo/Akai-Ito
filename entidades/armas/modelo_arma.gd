class_name ModeloArma
extends RefCounted
## Malla de un arma generada a partir de sus datos: el tipo da la silueta, las
## partes cambian piezas (cañón, mira, cargador, culata, cuerpo), el fabricante
## da los colores y la rareza, una franja que brilla.
##
## Ejes: la parte trasera del arma está en z = 0 y la boca hacia −Z; y = 0 es la
## línea del cañón y la empuñadura queda debajo. «construir» devuelve la malla y
## el largo total (para colocar la boca); también, por separado, la malla sin
## piezas móviles, el cargador y la corredera de bombeo o el cerrojo.

## Pomo de la palanca del cerrojo del francotirador, en reposo.
const POMO_CERROJO := Vector3(0.07, -0.03, -0.065)
const TIPOS := ["pistola", "subfusil", "escopeta", "rifle_asalto", "francotirador"]

static var _cache := {}
static var _materiales := {}


## Material liso (sin el relieve de ruido de Mallas, que en piezas tan
## pequeñas se ve como piedra).
static func _mat(color: Color, rugosidad: float, metalico := 0.0) -> StandardMaterial3D:
	var clave := "%s|%s|%s" % [color.to_html(), rugosidad, metalico]
	if not _materiales.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rugosidad
		m.metallic = metalico
		m.metallic_specular = 0.6
		_materiales[clave] = m
	return _materiales[clave]


static func construir(datos: DatosArma) -> Array:
	var tipo := _nombre_de(datos.tipo, "pistola")
	var partes := {}
	for parte in datos.partes:
		if parte:
			partes[parte.ranura] = _nombre_de(parte, "")
	var fabricante := _nombre_de(datos.fabricante, "")
	var color := datos.color()
	var clave := "%s|%s|%s|%s" % [tipo, partes, fabricante, color.to_html()]
	if not _cache.has(clave):
		var largo_base: float = datos.tipo.tamano_modelo.z if datos.tipo else 0.3
		_cache[clave] = _armar(tipo, partes, fabricante, color, largo_base)
	return _cache[clave]


static func _nombre_de(recurso: Resource, defecto: String) -> String:
	if recurso == null or recurso.resource_path == "":
		return defecto
	return recurso.resource_path.get_file().get_basename()


# --- Piezas -----------------------------------------------------------------

## Perfil lateral (f = distancia hacia delante, y = altura) extruido en X.
static func _lado(perfil: PackedVector2Array, grosor: float, mat: Material, x := 0.0) -> Array:
	return [Mallas.extruir(perfil, grosor, mat), Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0, 0))]


## Cilindro a lo largo del arma, de f0 a f1, a la altura y.
static func _cilindro(f0: float, f1: float, radio: float, mat: Material, y := 0.0, x := 0.0, segmentos := 10) -> Array:
	return [Mallas.tubo(PackedVector3Array([Vector3(x, y, -f0), Vector3(x, y, -f1)]), PackedFloat32Array([radio, radio]),
		segmentos, mat, true), Transform3D()]


## Pieza de torno acostada a lo largo del arma (perfil: radio, distancia).
static func _torno(perfil: PackedVector2Array, f: float, mat: Material, y := 0.0, segmentos := 12) -> Array:
	return [Mallas.torno(perfil, segmentos, Vector2.ONE, mat), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, y, -f))]


static func _caja(centro: Vector3, tamano: Vector3, mat: Material) -> Array:
	var caja := BoxMesh.new()
	caja.size = tamano
	caja.material = mat
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, caja.get_mesh_arrays())
	malla.surface_set_material(0, mat)
	return [malla, Transform3D(Basis(), centro)]


static func _armar(tipo: String, partes: Dictionary, fabricante: String, color_rareza: Color, largo_base: float) -> Array:
	# Colores del fabricante
	var metal := Mallas.material_foto("metal_placa", Color(0.42, 0.43, 0.46), 9.0, 0.85)
	var polimero := Mallas.material_foto("metal_placa", Color(0.13, 0.13, 0.14), 7.0, 0.1, false, 0.6)
	var acento := Mallas.material_foto("metal_placa", Color(1.2, 1.2, 1.25), 12.0, 0.95)
	match fabricante:
		"talleres_ichinose":
			polimero = Mallas.material_foto("cuero_tela", Color(0.55, 0.57, 0.4), 8.0)
			acento = Mallas.material_foto("metal_placa", Color(0.9, 0.75, 0.5), 10.0, 0.6)
		"forja_sanguinem":
			metal = Mallas.material_foto("metal_placa", Color(0.18, 0.15, 0.16), 9.0, 0.8)
			polimero = Mallas.material_foto("madera_oscura", Color(0.85, 0.5, 0.5), 5.0)
			acento = Mallas.material_foto("metal_placa", Color(1.3, 1.0, 0.45), 10.0, 0.95)
	var goma := Mallas.material_foto("cuero_tela", Color(0.3, 0.3, 0.3), 10.0)
	var vidrio := _mat(Color(0.1, 0.2, 0.25), 0.05, 0.3)
	var brillo := Mallas.material_brillante(color_rareza, 2.0)

	var canon: String = partes.get(DatosParteArma.Ranura.CANON, "canon_corto")
	var mira: String = partes.get(DatosParteArma.Ranura.MIRA, "mira_hierro")
	var cargador: String = partes.get(DatosParteArma.Ranura.CARGADOR, "cargador_estandar")
	var culata: String = partes.get(DatosParteArma.Ranura.CULATA, "culata_fija")
	var cuerpo: String = partes.get(DatosParteArma.Ranura.CUERPO, "cuerpo_estandar")

	var s := largo_base / 0.3 if tipo == "pistola" else 1.0
	var piezas := []
	# Piezas que se mueven aparte: el cargador (se saca al recargar) y la
	# corredera de bombeo o el cerrojo (se accionan tras cada disparo).
	var del_cargador := []
	var movil := []
	var largo_cuerpo := 0.0
	var radio_canon := 0.011
	var largo_canon := 0.0
	var alto_mira := 0.035
	var f_mira := 0.0
	var con_culata := culata != "sin_culata" and tipo != "pistola"

	match tipo:
		"pistola":
			largo_cuerpo = 0.2 * s
			var corredera := PackedVector2Array([Vector2(0.0, -0.005), Vector2(largo_cuerpo, -0.005), Vector2(largo_cuerpo, 0.025),
				Vector2(largo_cuerpo - 0.01, 0.033), Vector2(0.008, 0.033), Vector2(0.0, 0.026)])
			piezas.append(_lado(corredera, 0.032, metal))
			# Estrías de la corredera
			for k in 6:
				piezas.append(_caja(Vector3(0, 0.014, -0.012 - k * 0.006), Vector3(0.034, 0.03, 0.002), polimero))
			var armazon := PackedVector2Array([Vector2(0.012, -0.03), Vector2(largo_cuerpo - 0.02, -0.03), Vector2(largo_cuerpo - 0.02, -0.005),
				Vector2(0.012, -0.005)])
			piezas.append(_lado(armazon, 0.03, polimero))
			var empunadura := PackedVector2Array([Vector2(0.005, -0.03), Vector2(0.055, -0.03), Vector2(0.04, -0.13),
				Vector2(-0.012, -0.13), Vector2(-0.005, -0.07)])
			piezas.append(_lado(empunadura, 0.031, polimero))
			# Cachas con textura y base del cargador
			piezas.append(_lado(PackedVector2Array([Vector2(0.008, -0.04), Vector2(0.045, -0.04), Vector2(0.034, -0.115), Vector2(-0.004, -0.115)]),
				0.034, goma))
			# Cargador: cuerpo escondido dentro de la empuñadura y base que asoma
			del_cargador.append(_lado(PackedVector2Array([Vector2(0.006, -0.035), Vector2(0.042, -0.035), Vector2(0.03, -0.13), Vector2(-0.008, -0.13)]),
				0.022, metal))
			del_cargador.append(_lado(PackedVector2Array([Vector2(-0.014, -0.13), Vector2(0.042, -0.13), Vector2(0.044, -0.138), Vector2(-0.016, -0.138)]),
				0.033, brillo if cargador == "cargador_rapido" else metal))
			if cargador == "cargador_ampliado":
				del_cargador.append(_lado(PackedVector2Array([Vector2(-0.012, -0.138), Vector2(0.04, -0.138), Vector2(0.036, -0.18), Vector2(-0.01, -0.18)]),
					0.028, polimero))
			largo_canon = 0.012
			radio_canon = 0.008
			alto_mira = 0.04
			f_mira = largo_cuerpo - 0.015
		"subfusil":
			largo_cuerpo = 0.3
			piezas.append(_lado(PackedVector2Array([Vector2(0.0, -0.035), Vector2(largo_cuerpo, -0.035), Vector2(largo_cuerpo, 0.02),
				Vector2(largo_cuerpo - 0.02, 0.03), Vector2(0.02, 0.03), Vector2(0.0, 0.02)]), 0.042, metal))
			piezas.append(_lado(PackedVector2Array([Vector2(0.05, -0.035), Vector2(0.1, -0.035), Vector2(0.09, -0.14), Vector2(0.045, -0.14)]), 0.034, polimero))
			var largo_cargador := 0.2 if cargador == "cargador_ampliado" else 0.14
			del_cargador.append(_lado(PackedVector2Array([Vector2(0.16, -0.035), Vector2(0.19, -0.035), Vector2(0.2, -0.035 - largo_cargador),
				Vector2(0.17, -0.035 - largo_cargador)]), 0.026, polimero))
			if cargador == "cargador_rapido":
				del_cargador.append(_lado(PackedVector2Array([Vector2(0.16, -0.035), Vector2(0.19, -0.035), Vector2(0.2, -0.175), Vector2(0.17, -0.175)]), 0.026, polimero, 0.028))
			piezas.append(_caja(Vector3(0, -0.04, -0.13), Vector3(0.03, 0.02, 0.05), polimero))
			# Guardamonte
			piezas.append([Mallas.tubo(PackedVector3Array([Vector3(0, -0.035, -0.105), Vector3(0, -0.065, -0.115), Vector3(0, -0.07, -0.145), Vector3(0, -0.035, -0.16)]),
				PackedFloat32Array([0.005, 0.005, 0.005, 0.005]), 5, polimero), Transform3D()])
			largo_canon = 0.08
			f_mira = largo_cuerpo - 0.03
		"rifle_asalto":
			largo_cuerpo = 0.34
			# Cajón superior e inferior
			piezas.append(_lado(PackedVector2Array([Vector2(0.0, -0.005), Vector2(largo_cuerpo, -0.005), Vector2(largo_cuerpo, 0.028), Vector2(0.0, 0.028)]), 0.04, metal))
			piezas.append(_lado(PackedVector2Array([Vector2(0.01, -0.045), Vector2(0.2, -0.045), Vector2(0.22, -0.005), Vector2(0.0, -0.005)]), 0.038, metal))
			# Guardamanos con ranuras
			piezas.append(_lado(PackedVector2Array([Vector2(largo_cuerpo, -0.03), Vector2(largo_cuerpo + 0.22, -0.025), Vector2(largo_cuerpo + 0.22, 0.026),
				Vector2(largo_cuerpo, 0.028)]), 0.046, polimero))
			for k in 5:
				piezas.append(_caja(Vector3(0, 0.0, -(largo_cuerpo + 0.025 + k * 0.04)), Vector3(0.048, 0.012, 0.022), metal))
			# Riel superior
			for k in 14:
				piezas.append(_caja(Vector3(0, 0.032, -(0.02 + k * 0.022)), Vector3(0.024, 0.008, 0.012), metal))
			piezas.append(_lado(PackedVector2Array([Vector2(0.03, -0.045), Vector2(0.075, -0.045), Vector2(0.055, -0.15), Vector2(0.015, -0.145)]), 0.032, polimero))
			# Cargador curvo
			var curva := PackedVector2Array()
			var largo_c := 0.17 if cargador == "cargador_ampliado" else 0.12
			for k in 7:
				var t := k / 6.0
				curva.append(Vector2(0.14 + t * t * 0.05 + t * 0.02, -0.045 - t * largo_c))
			for k in range(6, -1, -1):
				var t := k / 6.0
				curva.append(Vector2(0.18 + t * t * 0.05 + t * 0.02, -0.045 - t * largo_c))
			del_cargador.append(_lado(curva, 0.026, polimero))
			if cargador == "cargador_rapido":
				del_cargador.append(_lado(curva, 0.026, polimero, 0.028))
				del_cargador.append(_caja(Vector3(0.014, -0.11, -0.17), Vector3(0.03, 0.012, 0.045), brillo))
			largo_canon = 0.12
			f_mira = 0.12
		"escopeta":
			largo_cuerpo = 0.22
			piezas.append(_lado(PackedVector2Array([Vector2(0.0, -0.04), Vector2(largo_cuerpo, -0.04), Vector2(largo_cuerpo, 0.02), Vector2(0.01, 0.03), Vector2(0.0, 0.02)]),
				0.048, metal))
			piezas.append(_lado(PackedVector2Array([Vector2(0.02, -0.04), Vector2(0.07, -0.04), Vector2(0.05, -0.13), Vector2(0.005, -0.125)]), 0.034, polimero))
			largo_canon = 0.46
			radio_canon = 0.014
			# Tubo de cartuchos y corredera de bombeo estriada
			var largo_tubo := 0.4 if cargador == "cargador_ampliado" else 0.32
			piezas.append(_cilindro(largo_cuerpo - 0.01, largo_cuerpo + largo_tubo, 0.012, metal, -0.028))
			var estrias := PackedVector2Array()
			for k in 9:
				estrias.append(Vector2(0.022 if k % 2 == 0 else 0.019, k * 0.018))
			movil.append(_torno(estrias, largo_cuerpo + 0.05, polimero, -0.028))
			if cargador == "cargador_rapido":
				for k in 4:
					piezas.append(_cilindro(0.06 + k * 0.025, 0.06 + k * 0.025 + 0.018, 0.01, brillo, -0.01, 0.03, 8))
			f_mira = largo_cuerpo + largo_canon - 0.02
			alto_mira = 0.02
		"francotirador":
			largo_cuerpo = 0.32
			piezas.append(_lado(PackedVector2Array([Vector2(0.0, -0.035), Vector2(largo_cuerpo, -0.035), Vector2(largo_cuerpo, 0.024), Vector2(0.0, 0.024)]), 0.042, metal))
			# Guardamanos largo y biela del cerrojo
			piezas.append(_lado(PackedVector2Array([Vector2(largo_cuerpo, -0.04), Vector2(largo_cuerpo + 0.25, -0.032), Vector2(largo_cuerpo + 0.25, 0.012),
				Vector2(largo_cuerpo, 0.02)]), 0.05, polimero))
			movil.append([Mallas.tubo(PackedVector3Array([Vector3(0.02, 0.01, -0.07), Vector3(0.06, -0.01, -0.07), POMO_CERROJO]),
				PackedFloat32Array([0.006, 0.006, 0.012]), 6, acento), Transform3D()])
			piezas.append(_lado(PackedVector2Array([Vector2(0.05, -0.035), Vector2(0.1, -0.035), Vector2(0.08, -0.14), Vector2(0.035, -0.135)]), 0.032, polimero))
			del_cargador.append(_lado(PackedVector2Array([Vector2(0.15, -0.035), Vector2(0.2, -0.035), Vector2(0.2, -0.09 if cargador != "cargador_ampliado" else -0.12),
				Vector2(0.15, -0.09 if cargador != "cargador_ampliado" else -0.12)]), 0.03, polimero))
			# Bípode plegado
			for lado in [-1.0, 1.0]:
				piezas.append([Mallas.tubo(PackedVector3Array([Vector3(0.012 * lado, -0.04, -(largo_cuerpo + 0.2)), Vector3(0.016 * lado, -0.045, -(largo_cuerpo + 0.04))]),
					PackedFloat32Array([0.005, 0.005]), 5, metal), Transform3D()])
			largo_canon = 0.36
			radio_canon = 0.01
			f_mira = 0.17
			alto_mira = 0.045

	# Cañón según la parte
	match canon:
		"canon_largo":
			largo_canon *= 1.3
		"canon_corto":
			largo_canon *= 0.85
	if canon == "canon_pesado":
		radio_canon *= 1.4
	var f_canon := largo_cuerpo + largo_canon
	if tipo == "pistola":
		piezas.append(_cilindro(largo_cuerpo - 0.005, f_canon, radio_canon, metal, 0.012))
	else:
		piezas.append(_cilindro(largo_cuerpo - 0.01, f_canon, radio_canon, metal, 0.0))
		if canon == "canon_pesado":
			# Funda perforada
			piezas.append(_cilindro(largo_cuerpo + 0.02, f_canon - 0.03, radio_canon * 1.6, polimero, 0.0, 0.0, 8))
		# Bocacha
		piezas.append(_torno(PackedVector2Array([Vector2(radio_canon * 1.5, 0.0), Vector2(radio_canon * 1.6, 0.01),
			Vector2(radio_canon * 1.6, 0.035), Vector2(radio_canon * 1.2, 0.045)]), f_canon - 0.005, metal, 0.0, 8))
		f_canon += 0.04

	# Mira
	match mira:
		"mira_telescopica":
			var f0 := f_mira - 0.1
			piezas.append(_torno(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.022, 0.04), Vector2(0.015, 0.06),
				Vector2(0.015, 0.16), Vector2(0.024, 0.19), Vector2(0.024, 0.23), Vector2(0.0, 0.23)]), f0 - 0.06, polimero, alto_mira + 0.02, 14))
			piezas.append(_torno(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.0, 0.002)]), f0 + 0.171, vidrio, alto_mira + 0.02, 14))
			for f in [f0, f0 + 0.1]:
				piezas.append(_caja(Vector3(0, alto_mira - 0.002, -f), Vector3(0.016, 0.03, 0.012), metal))
		"mira_holografica":
			piezas.append(_caja(Vector3(0, alto_mira - 0.002, -f_mira + 0.05), Vector3(0.03, 0.012, 0.06), metal))
			for lado in [-1.0, 1.0]:
				piezas.append(_caja(Vector3(0.015 * lado, alto_mira + 0.02, -f_mira + 0.03), Vector3(0.004, 0.035, 0.03), metal))
			piezas.append(_caja(Vector3(0, alto_mira + 0.038, -f_mira + 0.03), Vector3(0.034, 0.004, 0.03), metal))
			piezas.append(_caja(Vector3(0, alto_mira + 0.02, -f_mira + 0.03), Vector3(0.026, 0.032, 0.002), vidrio))
			piezas.append(_caja(Vector3(0, alto_mira + 0.02, -f_mira + 0.029), Vector3(0.004, 0.004, 0.002), Mallas.material_brillante(Color(1.0, 0.15, 0.1), 3.0)))
		_:
			piezas.append(_caja(Vector3(0, alto_mira - 0.005, -f_mira), Vector3(0.004, 0.014, 0.006), acento))
			for lado in [-1.0, 1.0]:
				piezas.append(_caja(Vector3(0.006 * lado, alto_mira - 0.005, -0.015), Vector3(0.004, 0.014, 0.006), acento))

	# Culata
	if con_culata:
		var pad := culata == "culata_acolchada"
		var forma := PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.0, -0.035), Vector2(-0.12, -0.07), Vector2(-0.22, -0.085),
			Vector2(-0.22, 0.02), Vector2(-0.1, 0.025)])
		if tipo == "subfusil":
			# Culata de alambre plegable
			for y in [0.01, -0.06]:
				piezas.append([Mallas.tubo(PackedVector3Array([Vector3(0, y, 0.0), Vector3(0, y * 0.8, 0.2)]), PackedFloat32Array([0.005, 0.005]), 5, metal), Transform3D()])
			piezas.append(_caja(Vector3(0, -0.02, 0.2), Vector3(0.02, 0.1, 0.012), goma if pad else metal))
		else:
			piezas.append(_lado(forma, 0.036, polimero))
			if tipo == "francotirador":
				piezas.append(_lado(PackedVector2Array([Vector2(-0.06, 0.02), Vector2(-0.18, 0.02), Vector2(-0.17, 0.045), Vector2(-0.07, 0.04)]), 0.03, polimero))
			if pad:
				piezas.append(_lado(PackedVector2Array([Vector2(-0.22, 0.024), Vector2(-0.22, -0.088), Vector2(-0.245, -0.09), Vector2(-0.245, 0.026)]), 0.04, goma))
	elif tipo != "pistola":
		piezas.append(_caja(Vector3(0, -0.005, 0.005), Vector3(0.03, 0.04, 0.012), polimero))

	# Placas de refuerzo o cuerpo aligerado
	if cuerpo == "cuerpo_reforzado":
		for lado in [-1.0, 1.0]:
			piezas.append(_caja(Vector3(0.024 * lado, 0.005, -largo_cuerpo * 0.5), Vector3(0.006, 0.03, largo_cuerpo * 0.6), acento))
	elif cuerpo == "cuerpo_ligero":
		for k in 3:
			piezas.append(_caja(Vector3(0, 0.0, -(largo_cuerpo * 0.3 + k * 0.035)), Vector3(0.05, 0.016, 0.018), goma))

	# Franja de rareza a los dos lados
	for lado in [-1.0, 1.0]:
		var ancho := 0.034 if tipo == "pistola" else 0.044
		piezas.append(_caja(Vector3(ancho * 0.5 * lado, 0.0 if tipo != "pistola" else 0.02, -largo_cuerpo * 0.5),
			Vector3(0.003, 0.006, largo_cuerpo * 0.55), brillo))

	# [malla completa, largo, malla sin piezas móviles, cargador, corredera o cerrojo]
	return [Mallas.unir(piezas + del_cargador + movil), f_canon, Mallas.unir(piezas),
		Mallas.unir(del_cargador) if not del_cargador.is_empty() else null,
		Mallas.unir(movil) if not movil.is_empty() else null]


# --- Manos en primera persona -------------------------------------------------

## Manos en primera persona. La derecha va unida a la empuñadura; la izquierda
## es una malla aparte, con el centro del agarre en el origen, para poder
## moverla al recargar. Devuelve un diccionario:
##   derecha, izquierda: mallas;
##   apoyo: dónde sujeta la izquierda el guardamanos (null en la pistola, que
##   la esconde fuera de la recarga);
##   pozo: boca del cargador, o la ventana de carga en la escopeta;
##   repuesto: cartucho que trae la izquierda en la escopeta (las demás
##   sacan y meten su propio cargador);
##   cartuchos: la escopeta carga cartucho a cartucho;
##   agarre: centro de la empuñadura; pomo: pomo de la palanca del cerrojo
##   (francotirador), para llevar ahí la mano derecha;
##   elevacion: cuánto se sube y acerca el arma al recargar para que se vea
##   la boca del cargador.
static func manos(datos: DatosArma) -> Dictionary:
	var tipo := _nombre_de(datos.tipo, "pistola")
	var clave := "manos|" + tipo
	if not _cache.has(clave):
		var guante := Mallas.material_foto("cuero_marron", Color(0.22, 0.2, 0.2), 14.0, 0.0, false, 0.7)
		var manga := Mallas.material_foto("tela_abrigo", Color(0.35, 0.36, 0.42), 9.0)
		# Centro de la empuñadura (f hacia delante, y) por tipo
		var agarres := {"pistola": Vector2(0.025, -0.08), "subfusil": Vector2(0.072, -0.09), "rifle_asalto": Vector2(0.045, -0.095),
			"escopeta": Vector2(0.037, -0.085), "francotirador": Vector2(0.067, -0.088)}
		var g: Vector2 = agarres.get(tipo, Vector2(0.03, -0.08))
		var centro := Vector3(0, g.y, -g.x)
		var eje := Vector3(0, 1, -0.22).normalized()
		var derecha := Mallas.unir(_mano(centro, eje, Vector3(0.55, 0, 0.83).normalized(), 0.02, guante, manga,
			Vector3(0.16, -0.24, 0.42), 1.0))
		var izquierda := Mallas.unir(_mano(Vector3.ZERO, Vector3(0, 0, -1), Vector3(-0.75, -0.66, 0).normalized(), 0.026,
			guante, manga, Vector3(-0.3, -0.3, 0.2), -1.0))
		var apoyos := {"subfusil": Vector2(0.27, -0.04), "rifle_asalto": Vector2(0.46, -0.035), "escopeta": Vector2(0.3, -0.03),
			"francotirador": Vector2(0.45, -0.04)}
		var pozos := {"pistola": Vector2(0.015, -0.15), "subfusil": Vector2(0.185, -0.19), "rifle_asalto": Vector2(0.23, -0.18),
			"escopeta": Vector2(0.15, -0.06), "francotirador": Vector2(0.175, -0.105)}
		var pozo: Vector2 = pozos.get(tipo, Vector2(0.1, -0.12))
		var apoyo: Variant = null
		if apoyos.has(tipo):
			var a: Vector2 = apoyos[tipo]
			apoyo = Vector3(0, a.y, -a.x)
		var cartuchos := tipo == "escopeta"
		_cache[clave] = {"derecha": derecha, "izquierda": izquierda, "apoyo": apoyo, "pozo": Vector3(0, pozo.y, -pozo.x),
			"repuesto": _cartucho() if cartuchos else null, "cartuchos": cartuchos, "agarre": centro, "pomo": POMO_CERROJO,
			"elevacion": {"pistola": Vector3(-0.06, 0.1, 0.03), "francotirador": Vector3(-0.07, 0.1, -0.1)}.get(tipo, Vector3(-0.1, 0.13, 0.0))}
	return _cache[clave]


## Cartucho de escopeta: tubo rojo con culote de latón, a lo largo de Z.
static func _cartucho() -> Mesh:
	return Mallas.unir([_cilindro(-0.03, 0.018, 0.011, _mat(Color(0.55, 0.06, 0.05), 0.5), 0.0, 0.0, 10),
		_cilindro(-0.032, -0.018, 0.0115, _mat(Color(0.8, 0.62, 0.3), 0.25, 0.9), 0.0, 0.0, 10)])


## Una mano que rodea un cilindro de eje «eje» y radio «radio» en «centro».
## La palma va del lado «palma»; los dedos se cierran alrededor; la manga
## termina en «codo» (relativo al centro).
static func _mano(centro: Vector3, eje: Vector3, palma: Vector3, radio: float, guante: Material, manga: Material,
		codo: Vector3, giro: float) -> Array:
	var piezas := []
	var palma_centro := centro + palma * (radio + 0.014)
	# Palma: un óvalo aplanado alineado con el eje
	var base := Basis(eje.cross(palma).normalized(), eje, palma)
	piezas.append([Mallas.torno(PackedVector2Array([Vector2(0.0, -0.045), Vector2(0.026, -0.035), Vector2(0.03, 0.0),
		Vector2(0.026, 0.035), Vector2(0.0, 0.045)]), 10, Vector2(1.0, 0.55), guante), Transform3D(base, palma_centro)])
	# Cuatro dedos que se cierran alrededor del cilindro
	for k in 4:
		var desplazamiento := eje * (0.027 - k * 0.018)
		var puntos := PackedVector3Array()
		var radios := PackedFloat32Array()
		for i in 6:
			var angulo := deg_to_rad(lerpf(25.0, 215.0 - k * 8.0, i / 5.0)) * giro
			puntos.append(centro + desplazamiento + palma.rotated(eje, angulo) * (radio + 0.011))
			radios.append(lerpf(0.0105, 0.0085, i / 5.0))
		piezas.append([Mallas.tubo(puntos, radios, 6, guante), Transform3D()])
	# Pulgar por el otro lado
	var pulgar := PackedVector3Array()
	for i in 4:
		var angulo := deg_to_rad(lerpf(-20.0, -120.0, i / 3.0)) * giro
		pulgar.append(centro + eje * (0.035 + i * 0.006) + palma.rotated(eje, angulo) * (radio + 0.012))
	piezas.append([Mallas.tubo(pulgar, PackedFloat32Array([0.012, 0.011, 0.01, 0.009]), 6, guante), Transform3D()])
	# Muñeca, puño de la manga y antebrazo hacia la cámara
	var muneca := palma_centro + palma * 0.01 - eje * 0.04
	var hacia_codo := centro + codo
	piezas.append([Mallas.tubo(PackedVector3Array([palma_centro - eje * 0.02, muneca, muneca.lerp(hacia_codo, 0.12)]),
		PackedFloat32Array([0.024, 0.024, 0.027]), 8, guante), Transform3D()])
	piezas.append([Mallas.tubo(PackedVector3Array([muneca.lerp(hacia_codo, 0.1), muneca.lerp(hacia_codo, 0.5), hacia_codo]),
		PackedFloat32Array([0.036, 0.042, 0.05]), 10, manga), Transform3D()])
	return piezas
