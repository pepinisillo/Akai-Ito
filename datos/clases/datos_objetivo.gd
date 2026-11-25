class_name DatosObjetivo
extends Resource
## Valores de un objetivo que hay que defender.

@export var nombre := "Objetivo"
@export var vida := 800.0
## Los enemigos multiplican su distancia al objetivo por este factor al elegir
## a quién atacar: menos de 1 hace que lo prefieran frente al jugador.
@export var factor_prioridad := 0.5
## Proporción de vida por debajo de la cual se avisa una sola vez del peligro.
@export_range(0.0, 1.0) var umbral_peligro := 0.3
