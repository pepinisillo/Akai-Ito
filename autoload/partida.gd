extends Node
## Estado de la partida que sobrevive al cambio de escena: personaje, dinero,
## nivel, experiencia y mejoras. Se guarda en user://partida.json en cada cambio.

signal dinero_cambiado(total: int)
signal experiencia_cambiada(experiencia: int, necesaria: int, nivel: int)
signal nivel_subido(nivel: int)
signal mejoras_cambiadas

const RUTA_GUARDADO := "user://partida.json"
const PROGRESION := preload("res://datos/progresion/progresion.tres")

## Personaje jugable: «yuu» o «mika». Elige habilidad, compañero y diálogos.
var personaje := "yuu"
var dinero := 0
var nivel := 1
var experiencia := 0
var puntos := 0
## Rango comprado de cada mejora, por id.
var rangos: Dictionary = {}
## Misiones superadas: { "mision_1": { "yuu": mejor tiempo en segundos } }.
var misiones: Dictionary = {}


func _ready() -> void:
	cargar()
	Eventos.enemigo_muerto.connect(func(_e: Node3D, datos: DatosEnemigo) -> void:
		sumar_experiencia(datos.experiencia))


func sumar_dinero(cantidad: int) -> void:
	dinero += cantidad
	dinero_cambiado.emit(dinero)
	guardar()


## Resta dinero si alcanza. Devuelve false (sin cobrar) si no alcanza.
func gastar(cantidad: int) -> bool:
	if cantidad > dinero:
		return false
	sumar_dinero(-cantidad)
	return true


func experiencia_necesaria() -> int:
	return roundi(PROGRESION.experiencia_base * pow(nivel, PROGRESION.crecimiento))


func sumar_experiencia(cantidad: int) -> void:
	if nivel >= PROGRESION.nivel_maximo or cantidad <= 0:
		return
	experiencia += cantidad
	while nivel < PROGRESION.nivel_maximo and experiencia >= experiencia_necesaria():
		experiencia -= experiencia_necesaria()
		nivel += 1
		puntos += PROGRESION.puntos_por_nivel
		nivel_subido.emit(nivel)
	experiencia_cambiada.emit(experiencia, experiencia_necesaria(), nivel)
	guardar()


func rango(mejora: DatosMejora) -> int:
	return rangos.get(mejora.id, 0)


func requisito_cumplido(mejora: DatosMejora) -> bool:
	return mejora.requisito == null or rango(mejora.requisito) >= 1


func puede_mejorar(mejora: DatosMejora) -> bool:
	return puntos > 0 and rango(mejora) < mejora.rangos and requisito_cumplido(mejora)


func mejorar(mejora: DatosMejora) -> bool:
	if not puede_mejorar(mejora):
		return false
	puntos -= 1
	rangos[mejora.id] = rango(mejora) + 1
	mejoras_cambiadas.emit()
	guardar()
	return true


## Suma de todas las mejoras compradas de un tipo de efecto.
func bonificacion(efecto: DatosMejora.Efecto) -> float:
	var total := 0.0
	for mejora in PROGRESION.mejoras:
		if mejora.efecto == efecto:
			total += mejora.valor_por_rango * rango(mejora)
	return total


## Anota una misión superada con el personaje actual. Devuelve true si el
## tiempo es el mejor hasta ahora con ese personaje.
func registrar_mision(mision: String, segundos: float) -> bool:
	var tiempos: Dictionary = misiones.get(mision, {})
	var anterior: float = tiempos.get(personaje, INF)
	var record := segundos < anterior
	if record:
		tiempos[personaje] = snappedf(segundos, 0.1)
	misiones[mision] = tiempos
	guardar()
	return record


## Mejor tiempo de una misión con un personaje, o -1 si no la ha superado.
func mejor_tiempo(mision: String, id_personaje := personaje) -> float:
	return misiones.get(mision, {}).get(id_personaje, -1.0)


## Vuelve al principio: nivel 1, sin mejoras ni dinero.
func reiniciar() -> void:
	dinero = 0
	nivel = 1
	experiencia = 0
	puntos = 0
	rangos.clear()
	misiones.clear()
	guardar()
	dinero_cambiado.emit(dinero)
	experiencia_cambiada.emit(experiencia, experiencia_necesaria(), nivel)
	mejoras_cambiadas.emit()


func guardar() -> void:
	var archivo := FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	if archivo:
		archivo.store_string(JSON.stringify({
			"dinero": dinero, "nivel": nivel, "experiencia": experiencia,
			"puntos": puntos, "rangos": rangos, "misiones": misiones}, "\t"))


func cargar() -> void:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		return
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_GUARDADO))
	if not datos is Dictionary:
		return
	dinero = int(datos.get("dinero", 0))
	nivel = int(datos.get("nivel", 1))
	experiencia = int(datos.get("experiencia", 0))
	puntos = int(datos.get("puntos", 0))
	rangos.clear()
	for clave in datos.get("rangos", {}):
		rangos[clave] = int(datos["rangos"][clave])
	misiones.clear()
	var guardadas: Variant = datos.get("misiones", {})
	if guardadas is Dictionary:
		for mision in guardadas:
			if guardadas[mision] is Dictionary:
				var tiempos := {}
				for id in guardadas[mision]:
					tiempos[id] = float(guardadas[mision][id])
				misiones[mision] = tiempos
