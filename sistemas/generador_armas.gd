class_name GeneradorArmas
extends RefCounted
## Genera armas al azar a partir de un catálogo de datos.
##
## Pasos: tipo → fabricante → una parte por ranura → rareza (sorteo por peso)
## → efecto. Después, construir() combina todo en un DatosArma.

## Límites para que ninguna combinación de partes deje un arma absurda.
const MULTIPLICADOR_MINIMO := 0.2
const REDUCCION_MINIMA := 0.1


static func generar(catalogo: DatosCatalogoArmas, nivel := 1,
		rng: RandomNumberGenerator = null) -> DatosArma:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var tipo: DatosTipoArma = _elegir(catalogo.tipos, rng)
	var fabricante: DatosFabricante = _elegir(catalogo.fabricantes, rng)
	var partes: Array[DatosParteArma] = []
	for ranura in DatosParteArma.Ranura.values():
		var opciones := catalogo.partes.filter(func(p: DatosParteArma) -> bool: return p.ranura == ranura)
		if not opciones.is_empty():
			partes.append(_elegir(opciones, rng))
	var rareza := _elegir_rareza(catalogo.rarezas, rng)
	var efecto := _elegir_efecto(catalogo, rareza, fabricante, rng)
	return construir(tipo, fabricante, partes, rareza, efecto, nivel, catalogo.mejora_dano_por_nivel)


## Combina las piezas en un arma. No usa azar: las mismas piezas dan la misma arma.
static func construir(tipo: DatosTipoArma, fabricante: DatosFabricante,
		partes: Array[DatosParteArma], rareza: DatosRareza, efecto: DatosEfecto,
		nivel := 1, mejora_por_nivel := 0.0) -> DatosArma:
	var arma := DatosArma.new()
	arma.tipo = tipo
	arma.fabricante = fabricante
	arma.partes = partes
	arma.rareza = rareza
	arma.efecto = efecto
	arma.nivel = nivel

	arma.dano = tipo.dano
	arma.disparos_por_segundo = tipo.disparos_por_segundo
	arma.perdigones = tipo.perdigones
	arma.dispersion_grados = tipo.dispersion_grados
	arma.alcance = tipo.alcance
	arma.automatica = tipo.automatica
	arma.zoom = tipo.zoom
	arma.cargador = tipo.cargador
	arma.reserva_maxima = tipo.reserva_maxima
	arma.tiempo_recarga = tipo.tiempo_recarga
	arma.retroceso_vertical = tipo.retroceso_vertical
	arma.retroceso_horizontal = tipo.retroceso_horizontal
	arma.recuperacion_retroceso = tipo.recuperacion_retroceso
	arma.sacudida = tipo.sacudida

	var suma := _sumar_modificadores(fabricante, partes)
	var E := DatosModificador.Estadistica
	arma.dano *= _aumentar(suma.get(E.DANO, 0.0))
	arma.disparos_por_segundo *= _aumentar(suma.get(E.CADENCIA, 0.0))
	arma.zoom = maxf(tipo.zoom * _aumentar(suma.get(E.ZOOM, 0.0)), 1.0)
	arma.cargador = maxi(roundi(tipo.cargador * _aumentar(suma.get(E.CARGADOR, 0.0))), 1)
	# En estas tres, mejorar significa reducir el valor.
	arma.dispersion_grados *= _reducir(suma.get(E.PRECISION, 0.0))
	arma.tiempo_recarga *= _reducir(suma.get(E.RECARGA, 0.0))
	var retroceso := _reducir(suma.get(E.RETROCESO, 0.0))
	arma.retroceso_vertical *= retroceso
	arma.retroceso_horizontal *= retroceso
	arma.sacudida = clampf(arma.sacudida * retroceso, 0.0, 1.0)

	if rareza:
		arma.dano *= rareza.multiplicador_dano
	arma.dano *= 1.0 + mejora_por_nivel * (nivel - 1)
	if efecto and efecto.tipo == DatosEfecto.Tipo.HAMBRE:
		arma.dano *= efecto.potencia

	arma.nombre = tipo.nombre
	if fabricante:
		arma.nombre += " " + fabricante.nombre_corto
	if efecto:
		arma.nombre += " " + efecto.sufijo
	return arma


static func _sumar_modificadores(fabricante: DatosFabricante, partes: Array[DatosParteArma]) -> Dictionary:
	var modificadores: Array[DatosModificador] = []
	if fabricante:
		modificadores.append_array(fabricante.modificadores)
	for parte in partes:
		modificadores.append_array(parte.modificadores)
	var suma := {}
	for m in modificadores:
		suma[m.estadistica] = suma.get(m.estadistica, 0.0) + m.valor
	return suma


static func _aumentar(fraccion: float) -> float:
	return maxf(1.0 + fraccion, MULTIPLICADOR_MINIMO)


static func _reducir(fraccion: float) -> float:
	return maxf(1.0 - fraccion, REDUCCION_MINIMA)


static func _elegir(lista: Array, rng: RandomNumberGenerator) -> Variant:
	if lista.is_empty():
		return null
	return lista[rng.randi_range(0, lista.size() - 1)]


static func _elegir_rareza(rarezas: Array[DatosRareza], rng: RandomNumberGenerator) -> DatosRareza:
	var total := 0.0
	for r in rarezas:
		total += r.peso
	var sorteo := rng.randf() * total
	for r in rarezas:
		sorteo -= r.peso
		if sorteo <= 0.0:
			return r
	return rarezas.back()


static func _elegir_efecto(catalogo: DatosCatalogoArmas, rareza: DatosRareza,
		fabricante: DatosFabricante, rng: RandomNumberGenerator) -> DatosEfecto:
	if rareza.efecto_forzado:
		return rareza.efecto_forzado
	if rng.randf() >= rareza.probabilidad_efecto:
		return null
	if fabricante and fabricante.efecto_preferido and rng.randf() < fabricante.probabilidad_preferido:
		return fabricante.efecto_preferido
	var opciones := catalogo.efectos.filter(func(e: DatosEfecto) -> bool: return not e.solo_malditas)
	return _elegir(opciones, rng)
