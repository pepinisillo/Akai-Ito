class_name DatosOleadas
extends Resource
## Secuencia de oleadas de una arena.

@export var oleadas: Array[DatosOleada] = []
## Segundos antes de la primera oleada.
@export var espera_inicial := 5.0
## Segundos de descanso entre oleadas, para recoger botín y comparar armas.
@export var descanso := 10.0
## Jefe tras la última oleada (opcional). Aparece en el nodo PuntoJefe del gestor.
@export var escena_jefe: PackedScene
@export var espera_jefe := 8.0
