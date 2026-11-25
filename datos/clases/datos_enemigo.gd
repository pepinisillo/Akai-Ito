class_name DatosEnemigo
extends Resource
## Valores de un tipo de enemigo.

@export var nombre := "Enemigo"
@export var vida := 60.0
@export var dano := 10.0
## Multiplicador del daño recibido en el punto débil.
@export var multiplicador_punto_debil := 2.0

@export_group("Botín")
## Probabilidad (0 a 1) de soltar un arma al morir.
@export_range(0.0, 1.0) var probabilidad_arma := 0.5
## Nivel de las armas que suelta.
@export var nivel := 1

@export_group("Movimiento")
## Velocidad de persecución, en m/s.
@export var velocidad := 4.5
@export var aceleracion := 25.0
## Grados por segundo al girar hacia el objetivo.
@export var velocidad_giro := 540.0

@export_group("Ataque cuerpo a cuerpo")
## Distancia, en metros, a la que empieza el ataque.
@export var alcance_ataque := 1.6
## Segundos de aviso antes del golpe: la ventana para esquivar.
@export var preparacion_ataque := 0.4
## Segundos entre un ataque y el siguiente.
@export var enfriamiento_ataque := 1.0
