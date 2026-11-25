class_name ZonaGolpe
extends Area3D
## Zona que recibe balas y pasa el daño, multiplicado, a un componente Salud.
##
## Va en la capa 5 (golpes). Una entidad puede tener varias: el cuerpo con
## multiplicador 1 y el punto débil con el multiplicador crítico.

@export var salud: Salud
@export var es_punto_debil := false
## La entidad lo fija desde sus datos en _ready().
@export var multiplicador := 1.0


func recibir_bala(dano: float, _punto: Vector3, _direccion: Vector3) -> void:
	salud.recibir_dano(dano * multiplicador, es_punto_debil)


## Deja de recibir balas (por ejemplo, al morir la entidad).
func desactivar() -> void:
	set_deferred("collision_layer", 0)
