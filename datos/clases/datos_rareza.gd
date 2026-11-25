class_name DatosRareza
extends Resource
## Rareza de un arma: color, multiplicador de daño y probabilidad de efecto.

@export var nombre := "Común"
## Posición en la escala: 0 = común. Sirve para comparar rarezas.
@export var orden := 0
@export var color := Color.WHITE
## Multiplica el daño final del arma.
@export var multiplicador_dano := 1.0
## Probabilidad (0 a 1) de que el arma tenga un efecto especial.
@export_range(0.0, 1.0) var probabilidad_efecto := 0.0
## Peso relativo al sortear la rareza: más peso, más frecuente.
@export var peso := 1.0
## Si existe, el arma siempre lleva este efecto (las malditas llevan Hambre).
@export var efecto_forzado: DatosEfecto
