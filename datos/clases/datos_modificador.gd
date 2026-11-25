class_name DatosModificador
extends Resource
## Cambio porcentual a una estadística, aportado por una parte o un fabricante.
##
## Convención: un valor positivo siempre es una mejora. +0,2 de precisión
## reduce la dispersión; +0,2 de recarga recarga más rápido; +0,2 de retroceso
## lo reduce.

enum Estadistica { DANO, PRECISION, CADENCIA, RECARGA, RETROCESO, CARGADOR, ZOOM }

const NOMBRES := {
	Estadistica.DANO: "Daño",
	Estadistica.PRECISION: "Precisión",
	Estadistica.CADENCIA: "Cadencia",
	Estadistica.RECARGA: "Recarga",
	Estadistica.RETROCESO: "Control de retroceso",
	Estadistica.CARGADOR: "Cargador",
	Estadistica.ZOOM: "Zoom",
}

@export var estadistica: Estadistica
## Fracción: 0,15 = un 15 % mejor; un valor negativo empeora.
@export var valor := 0.0
