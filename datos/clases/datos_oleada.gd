class_name DatosOleada
extends Resource
## Una oleada: grupos de enemigos que aparecen escalonados.

@export var grupos: Array[DatosGrupoEnemigos] = []


func total_enemigos() -> int:
	var total := 0
	for grupo in grupos:
		total += grupo.cantidad
	return total
