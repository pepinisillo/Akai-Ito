class_name DatosJefe
extends DatosEnemigo
## Valores extra del jefe noble vampiro.

@export_group("Fases")
## Proporción de vida a la que empieza cada fase.
@export_range(0.0, 1.0) var umbral_fase_2 := 0.66
@export_range(0.0, 1.0) var umbral_fase_3 := 0.33
## Multiplicador de velocidad y de rapidez del aviso en la fase 3.
@export var multiplicador_fase_3 := 1.3
## Segundos de descanso tras cada ataque, por fase.
@export var descanso_por_fase: Array[float] = [1.4, 1.0, 0.7]

@export_group("Ataques")
## Distancia a la que deja de acercarse y ataca.
@export var distancia_preferida := 7.0
## Segundos de destello antes de cada ataque.
@export var aviso_ataque := 0.8

@export_subgroup("Tajo")
@export var velocidad_tajo := 16.0
@export var duracion_tajo := 0.45
@export var radio_tajo := 2.2
@export var dano_tajo := 20.0

@export_subgroup("Ráfaga")
@export var proyectiles_por_fase: Array[int] = [5, 7, 9]
## Ángulo total del abanico, en grados.
@export var apertura_rafaga := 50.0
@export var velocidad_proyectil := 11.0
@export var dano_proyectil := 10.0

@export_subgroup("Invocar (desde la fase 2)")
@export var esbirros_por_invocacion := 2
@export var esbirros_maximos := 4
