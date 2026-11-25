class_name DatosParteArma
extends Resource
## Pieza intercambiable de un arma. Cada arma generada lleva una por ranura.

enum Ranura { CUERPO, CANON, MIRA, CARGADOR, CULATA }

@export var nombre := "Parte"
@export var ranura: Ranura
## Una o dos estadísticas que la parte modifica.
@export var modificadores: Array[DatosModificador] = []
