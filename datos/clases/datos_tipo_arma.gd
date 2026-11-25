class_name DatosTipoArma
extends Resource
## Estadísticas base de un tipo de arma (pistola, escopeta…), antes de partes y rareza.

@export var nombre := "Pistola"

@export_group("Disparo")
@export var dano := 12.0
@export var disparos_por_segundo := 4.0
@export_range(1, 16) var perdigones := 1
@export var dispersion_grados := 0.6
@export var alcance := 40.0
@export var automatica := false
## Aumento de la imagen al apuntar: 1 = sin zoom.
@export var zoom := 1.2

@export_group("Munición")
@export var cargador := 12
@export var reserva_maxima := 72
@export var tiempo_recarga := 1.3

@export_group("Retroceso")
@export var retroceso_vertical := 1.6
@export var retroceso_horizontal := 0.5
@export var recuperacion_retroceso := 9.0
@export_range(0.0, 1.0) var sacudida := 0.25

@export_group("Modelo provisional")
## Tamaño de la caja que representa el arma mientras no hay modelos.
@export var tamano_modelo := Vector3(0.07, 0.09, 0.3)
