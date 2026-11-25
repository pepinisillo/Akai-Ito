class_name DatosRecogible
extends Resource
## Objeto que se recoge al tocarlo.
##
## Significado de «cantidad» según el tipo:
##   MUNICION: fracción de la reserva máxima que se repone en cada arma.
##   VIAL: vida que cura.
##   DINERO: valor por defecto (el enemigo lo sortea entre su mínimo y máximo).

enum Tipo { MUNICION, VIAL, DINERO }

@export var nombre := "Recogible"
@export var tipo: Tipo
@export var cantidad := 1.0
## Distancia desde la que vuela hacia el jugador, si este lo puede usar.
@export var radio_atraccion := 3.5
## Modelo provisional.
@export var malla: Mesh
