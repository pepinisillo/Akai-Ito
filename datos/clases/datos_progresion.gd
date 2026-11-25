class_name DatosProgresion
extends Resource
## Curva de niveles y árbol de habilidades.

## Experiencia para pasar del nivel N al N+1: base × N^crecimiento.
@export var experiencia_base := 100.0
@export var crecimiento := 1.3
@export var nivel_maximo := 20
@export var puntos_por_nivel := 1
## Segundos sin recibir daño antes de que actúe la regeneración.
@export var retraso_regeneracion := 4.0
@export var nombres_ramas: Array[String] = ["Cuerpo", "Armas"]
@export var mejoras: Array[DatosMejora] = []
