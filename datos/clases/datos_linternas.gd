class_name DatosLinternas
extends Resource
## Atracción de enemigos por las linternas encendidas.

## Vida de cada linterna (se apaga al llegar a 0).
@export var vida_linterna := 25.0
## Segundos entre llamadas de enemigos.
@export var intervalo := 10.0
## En cada llamada aparece un enemigo por cada tantas linternas encendidas (redondeando hacia arriba).
@export var linternas_por_enemigo := 4
## Máximo de enemigos atraídos vivos a la vez.
@export var maximo_atraidos := 10
## Distancia, en metros, a la que aparecen alrededor de la linterna.
@export var distancia_minima := 5.0
@export var distancia_maxima := 9.0
## Los enemigos no aparecen más cerca del jugador que esto.
@export var distancia_al_jugador := 8.0
