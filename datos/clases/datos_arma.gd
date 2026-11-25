class_name DatosArma
extends Resource
## Estadísticas finales de un arma concreta.
##
## A partir del paso 4, el generador de armas crea estos recursos combinando
## tipo, partes, rareza y fabricante. Mientras tanto se definen a mano.

@export var nombre := "Arma"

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
