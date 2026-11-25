class_name DatosEnemigoEmbestida
extends DatosEnemigo
## Valores extra de un enemigo que embiste en línea recta.

@export_group("Embestida")
## Banda de distancia al objetivo en la que puede embestir, en metros.
@export var distancia_minima_embestida := 5.0
@export var distancia_maxima_embestida := 16.0
## Segundos de aviso (tiembla y destella) antes de arrancar.
@export var aviso_embestida := 0.9
@export var velocidad_embestida := 13.0
@export var duracion_embestida := 1.1
@export var dano_embestida := 30.0
## Distancia a la que la embestida golpea al objetivo.
@export var radio_golpe_embestida := 1.8
@export var enfriamiento_embestida := 5.0
## Segundos aturdido tras chocar contra una pared.
@export var aturdimiento := 1.5
