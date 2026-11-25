extends Node
## Estado de la partida que sobrevive al cambio de escena: por ahora, el dinero.

signal dinero_cambiado(total: int)

var dinero := 0


func sumar_dinero(cantidad: int) -> void:
	dinero += cantidad
	dinero_cambiado.emit(dinero)
