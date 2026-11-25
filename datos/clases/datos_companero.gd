class_name DatosCompanero
extends Resource
## Valores del compañero controlado por la IA.

## Nombre mostrado y clave de quien habla en los diálogos.
@export var nombre := "Compañero"
@export var id := "companero"
@export var vida := 150.0
## Aspecto provisional: color del abrigo y si tiene ojos rojos (vampiro).
@export var color_abrigo := Color(0.72, 0.76, 0.86)
@export var ojos_rojos := true
## Modelo 3D (escena o .glb) que reemplaza a las formas provisionales.
## Un archivo «res://modelos/locales/<id>.glb» tiene prioridad; sin ninguno
## de los dos se usan las formas provisionales. Ver docs/modelos.md.
@export var modelo: PackedScene

@export_group("Seguir")
@export var velocidad := 5.0
@export var velocidad_correr := 8.0
@export var aceleracion := 30.0
@export var velocidad_giro := 540.0
## Posición respecto al jugador (x: derecha, z: detrás), en metros.
@export var posicion_relativa := Vector3(1.6, 0.0, 2.2)
## Distancia a esa posición a partir de la cual se mueve.
@export var margen_seguir := 1.2
## Si el jugador está más lejos, corre.
@export var distancia_correr := 7.0

@export_group("Combate")
## Distancia máxima a la que elige enemigos.
@export var alcance := 25.0
## Segundos entre ver a un enemigo y empezar a dispararle.
@export var tiempo_reaccion := 0.5

@export_group("Derribos")
## Segundos que tarda en levantar al jugador.
@export var tiempo_levantar_jugador := 3.0
## Segundos que el jugador mantiene «interactuar» para levantarlo.
@export var tiempo_para_ser_levantado := 2.0
## Fracción de la vida con la que se levanta (él o el jugador).
@export_range(0.1, 1.0) var vida_al_levantar := 0.5
