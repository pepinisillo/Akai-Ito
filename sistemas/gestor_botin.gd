class_name GestorBotin
extends Node3D
## Suelta armas generadas cuando muere un enemigo. Va como nodo en cada arena.

@export var catalogo: DatosCatalogoArmas
@export var escena_botin: PackedScene
## Armas generadas en fila sobre este nodo al empezar, para probar el generador.
## En las arenas de juego vale 0.
@export var armas_de_prueba := 0
@export var separacion_de_prueba := 1.5


func _ready() -> void:
	Eventos.enemigo_muerto.connect(_al_morir_enemigo)
	for i in armas_de_prueba:
		var desplazamiento := (i - (armas_de_prueba - 1) / 2.0) * separacion_de_prueba
		soltar(GeneradorArmas.generar(catalogo), global_position + Vector3(desplazamiento, 0.0, 0.0))


func soltar(datos: DatosArma, posicion: Vector3) -> BotinArma:
	var botin: BotinArma = escena_botin.instantiate()
	botin.datos = datos
	add_child(botin)
	botin.global_position = posicion
	return botin


func _al_morir_enemigo(enemigo: Node3D, datos: DatosEnemigo) -> void:
	if randf() < datos.probabilidad_arma:
		soltar(GeneradorArmas.generar(catalogo, datos.nivel), enemigo.global_position)
