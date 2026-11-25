class_name DatosArma
extends Resource
## Estadísticas finales de un arma concreta.
##
## El generador de armas crea estos recursos combinando tipo, partes, rareza,
## fabricante y efecto. También se pueden definir a mano (arma inicial).

@export var nombre := "Arma"
@export var nivel := 1

@export_group("Origen")
@export var tipo: DatosTipoArma
@export var fabricante: DatosFabricante
@export var partes: Array[DatosParteArma] = []
@export var rareza: DatosRareza
@export var efecto: DatosEfecto

@export_group("Disparo")
## Daño de cada bala o perdigón.
@export var dano := 12.0
@export var disparos_por_segundo := 4.0
## Balas por disparo: 1 en casi todas las armas, varias en escopetas.
@export_range(1, 16) var perdigones := 1
## Radio del cono de dispersión, en grados.
@export var dispersion_grados := 0.6
## Distancia máxima de la bala, en metros.
@export var alcance := 40.0
## Disparo continuo mientras se mantiene el gatillo.
@export var automatica := false
## Aumento de la imagen al apuntar: 1 = sin zoom.
@export var zoom := 1.2

@export_group("Munición")
@export var cargador := 12
@export var reserva_maxima := 72
## Segundos que tarda la recarga.
@export var tiempo_recarga := 1.3

@export_group("Retroceso")
## Grados que sube la mira con cada disparo.
@export var retroceso_vertical := 1.6
## Grados máximos de desvío lateral al azar por disparo.
@export var retroceso_horizontal := 0.5
## Rapidez con la que la mira vuelve a su sitio.
@export var recuperacion_retroceso := 9.0
## Intensidad de la sacudida de cámara por disparo (0 a 1).
@export_range(0.0, 1.0) var sacudida := 0.25


func color() -> Color:
	return rareza.color if rareza else Color.WHITE


func tiene_efecto(tipo_efecto: DatosEfecto.Tipo) -> bool:
	return efecto != null and efecto.tipo == tipo_efecto


## Daño teórico por segundo, sin contar recargas ni críticos.
func dano_por_segundo() -> float:
	return dano * perdigones * disparos_por_segundo


## Resumen de una o dos líneas para el HUD.
func resumen() -> String:
	var dano_texto := formato(dano) + (" ×%d" % perdigones if perdigones > 1 else "")
	var texto := "Daño %s  ·  %s/s  ·  Cargador %d  ·  Recarga %s s" % [
		dano_texto, formato(disparos_por_segundo, 1), cargador, formato(tiempo_recarga, 1)]
	if efecto:
		texto += "\n" + efecto.descripcion
	return texto


## Número con coma decimal, como se escribe en español.
static func formato(valor: float, decimales := 0) -> String:
	return String.num(valor, decimales).replace(".", ",")
