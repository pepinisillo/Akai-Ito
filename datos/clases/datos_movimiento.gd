class_name DatosMovimiento
extends Resource
## Valores de movimiento de un personaje en primera persona.

@export_group("Velocidad (m/s)")
@export var velocidad_caminar := 5.0
@export var velocidad_correr := 8.0
@export var velocidad_agachado := 2.5

@export_group("Aceleración (m/s²)")
## Qué tan rápido se alcanza la velocidad deseada en el suelo.
@export var aceleracion_suelo := 45.0
## Control en el aire: más bajo que en el suelo para que el salto tenga peso.
@export var aceleracion_aire := 12.0

@export_group("Salto")
@export var velocidad_salto := 5.2

@export_group("Altura (m)")
@export var altura_de_pie := 1.8
@export var altura_agachado := 1.0
## Distancia entre la cámara y la parte superior de la cápsula.
@export var margen_cabeza := 0.15
## Rapidez de la transición entre de pie y agachado.
@export var rapidez_agacharse := 10.0

@export_group("Cámara")
## Radianes de giro por píxel de movimiento del mouse.
@export var sensibilidad_mouse := 0.0025
@export var angulo_vertical_max := 89.0
