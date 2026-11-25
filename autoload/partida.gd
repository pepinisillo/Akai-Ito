extends Node
## Estado de la partida que sobrevive al cambio de escena.

signal dinero_cambiado(total: int)

## Personaje jugable: «yuu» o «mika». Elige el archivo de diálogos.
var personaje := "yuu"
var dinero := 0


func sumar_dinero(cantidad: int) -> void:
	dinero += cantidad
	dinero_cambiado.emit(dinero)
