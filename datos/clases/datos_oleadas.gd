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
## Si es true, el jefe no aparece hasta que otro sistema llame a
## GestorOleadas.desbloquear_jefe() (por ejemplo, al apagar todas las linternas).
@export var jefe_requiere_desbloqueo := false
## Asedio final tras el jefe (opcional): los grupos aparecen sin parar, cada uno
## con su intervalo, hasta que se acaba el tiempo. 0 = sin asedio.
@export var duracion_asedio := 0.0
@export var grupos_asedio: Array[DatosGrupoEnemigos] = []
