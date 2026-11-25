class_name DatosOleadas
extends Resource
## Secuencia de oleadas de una arena.

@export var oleadas: Array[DatosOleada] = []
## Segundos antes de la primera oleada.
@export var espera_inicial := 5.0
## Segundos de descanso entre oleadas, para recoger botín y comparar armas.
@export var descanso := 10.0
