class_name DirectorArena
extends Node
## Une la arena con los diálogos: carga el archivo de la misión, abre la escena
## de inicio al empezar y la escena final al superar la arena.

@export var mision := "prueba"
## Segundos entre superar la arena y la escena final.
@export var espera_escena_final := 2.5
## Escena a la que se vuelve al terminar (vacío: se queda en la arena).
@export_file("*.tscn") var escena_al_terminar := "res://ui/menu_inicio.tscn"


func _ready() -> void:
	Dialogos.cargar(mision, Partida.personaje)
	Eventos.arena_superada.connect(_al_superar_arena)
	# Se espera un cuadro para que el HUD ya esté escuchando.
	Dialogos.iniciar_escena.call_deferred("inicio")


func _al_superar_arena() -> void:
	Dialogos.disparar("arena_superada")
	await get_tree().create_timer(espera_escena_final).timeout
	if Dialogos.iniciar_escena("final"):
		await Dialogos.escena_terminada
	if escena_al_terminar != "":
		get_tree().change_scene_to_file(escena_al_terminar)
