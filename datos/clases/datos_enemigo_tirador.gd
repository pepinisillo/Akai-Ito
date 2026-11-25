class_name DatosEnemigoTirador
extends DatosEnemigo
## Valores extra de un enemigo que dispara desde cobertura.

@export_group("Disparo a distancia")
## Banda de distancia al objetivo en la que busca cobertura, en metros.
@export var distancia_minima := 6.0
@export var distancia_maxima := 18.0
## Segundos agachado entre ráfagas.
@export var tiempo_cubierto := 1.6
## Segundos que el láser apunta antes de la primera bala: la ventana para cubrirse.
@export var tiempo_aviso := 0.6
## Segundos sin ver al objetivo antes de cambiar de cobertura.
@export var tiempo_sin_vision := 1.2
@export var balas_por_rafaga := 3
@export var disparos_por_segundo := 5.0
@export var dispersion_grados := 2.5
@export var alcance_disparo := 35.0
