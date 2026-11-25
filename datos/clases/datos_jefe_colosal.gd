class_name DatosJefeColosal
extends DatosEnemigo
## Valores extra del Jinete colosal.

@export_group("Fases")
@export_range(0.0, 1.0) var umbral_fase_2 := 0.66
@export_range(0.0, 1.0) var umbral_fase_3 := 0.33
## Segundos de descanso tras cada ataque, por fase.
@export var descanso_por_fase: Array[float] = [2.0, 1.5, 1.0]
## Distancia a la que deja de acercarse y ataca.
@export var distancia_ataque := 7.0

@export_subgroup("Pisotón")
## Radio del área de daño; quien esté en el aire al caer el golpe no recibe daño.
@export var radio_pisoton := 7.0
@export var aviso_pisoton := 1.2
@export var dano_pisoton := 35.0

@export_subgroup("Embestida")
@export var aviso_embestida := 1.0
@export var velocidad_embestida := 12.0
@export var duracion_embestida := 1.5
@export var radio_golpe_embestida := 3.0
@export var dano_embestida := 40.0
@export var aturdimiento := 2.0

@export_subgroup("Crías (desde la fase 2)")
@export var crias_por_invocacion := 3
@export var crias_maximas := 6
