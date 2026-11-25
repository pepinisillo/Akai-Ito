class_name GestorBotin
extends Node3D
## Suelta botín cuando muere un enemigo: armas generadas, munición, viales y
## dinero, según las probabilidades de sus datos. Va como nodo en cada arena.

## Radio en el que se esparcen los objetos alrededor del enemigo.
const DISPERSION := 0.8

@export var catalogo: DatosCatalogoArmas
@export var escena_botin: PackedScene
@export var escena_recogible: PackedScene
@export var municion: DatosRecogible
@export var vial: DatosRecogible
@export var dinero: DatosRecogible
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


func soltar_recogible(datos: DatosRecogible, posicion: Vector3, cantidad := -1.0) -> Recogible:
	var recogible: Recogible = escena_recogible.instantiate()
	recogible.datos = datos
	recogible.cantidad = cantidad
	add_child(recogible)
	recogible.global_position = posicion
	return recogible


func _al_morir_enemigo(enemigo: Node3D, datos: DatosEnemigo) -> void:
	var origen := enemigo.global_position
	if randf() < datos.probabilidad_arma:
		soltar(GeneradorArmas.generar(catalogo, datos.nivel), origen)
	if municion and randf() < datos.probabilidad_municion:
		soltar_recogible(municion, _cerca_de(origen))
	if vial and randf() < datos.probabilidad_vial:
		soltar_recogible(vial, _cerca_de(origen))
	if dinero and datos.dinero_maximo > 0:
		soltar_recogible(dinero, _cerca_de(origen), randi_range(datos.dinero_minimo, datos.dinero_maximo))


func _cerca_de(origen: Vector3) -> Vector3:
	return origen + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * DISPERSION
