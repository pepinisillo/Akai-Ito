class_name DatosFabricante
extends Resource
## Familia de armas con un estilo propio (precisas, rápidas, de daño alto…).

@export var nombre := "Fabricante"
## Se añade al nombre del arma: «Rifle de asalto Hīragi».
@export var nombre_corto := "Fabricante"
@export var modificadores: Array[DatosModificador] = []
## Efecto que el fabricante elige con más frecuencia cuando el arma tiene efecto.
@export var efecto_preferido: DatosEfecto
@export_range(0.0, 1.0) var probabilidad_preferido := 0.0
