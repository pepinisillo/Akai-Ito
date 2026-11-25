class_name DatosGrupoEnemigos
extends Resource
## Varios enemigos de un mismo tipo dentro de una oleada.

@export var escena: PackedScene
@export var cantidad := 3
## Segundos desde el inicio de la oleada hasta que aparece el primero.
@export var retraso := 0.0
## Segundos entre la aparición de un enemigo y el siguiente.
@export var intervalo := 1.5
