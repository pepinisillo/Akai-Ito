class_name DatosHabilidadEmbestida
extends DatosHabilidad
## Valores extra de una habilidad de embestida que atraviesa enemigos.

@export_group("Embestida")
@export var velocidad_embestida := 22.0
@export var duracion_embestida := 0.35
## Radio de la esfera que detecta a los enemigos atravesados.
@export var radio_embestida := 1.3
@export var dano_embestida := 45.0
## Vida que recupera por cada enemigo atravesado.
@export var curacion_por_impacto := 8.0
