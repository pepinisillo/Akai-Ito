class_name DirectorArena
extends Node
## Une la arena con los diálogos: carga el archivo de la misión, abre la escena
## de inicio al empezar y la escena final al superar la arena. También lleva
## las estadísticas de la partida y las muestra en el resumen final.

const RESUMEN := preload("res://ui/resumen_mision.tscn")

@export var mision := "prueba"
## Segundos entre superar la arena y la escena final.
@export var espera_escena_final := 2.5
## Escena a la que se vuelve al terminar (vacío: se queda en la arena).
@export_file("*.tscn") var escena_al_terminar := "res://ui/menu_inicio.tscn"
## Si se muestra la pantalla de resultados y se guarda el mejor tiempo.
@export var mostrar_resumen := true

## Segundos de juego (sin contar pausas ni conversaciones).
var tiempo := 0.0
var bajas := 0
var dano := 0.0
var criticos := 0
var derribos := 0
var _dinero_inicial := 0
var _superada := false


func _ready() -> void:
	Dialogos.cargar(mision, Partida.personaje)
	Eventos.arena_superada.connect(_al_superar_arena)
	Eventos.enemigo_muerto.connect(func(_e: Node3D, _d: DatosEnemigo) -> void: bajas += 1)
	Eventos.dano_infligido.connect(func(_p: Vector3, cantidad: float, critico: bool) -> void:
		dano += cantidad
		criticos += int(critico))
	Eventos.jugador_derribado.connect(func() -> void: derribos += 1)
	_dinero_inicial = Partida.dinero
	# Se espera un cuadro para que el HUD ya esté escuchando.
	Dialogos.iniciar_escena.call_deferred("inicio")


func _process(delta: float) -> void:
	if not _superada:
		tiempo += delta


func estadisticas() -> Array:
	return [
		["Tiempo", ResumenMision.formato_tiempo(tiempo)],
		["Enemigos derrotados", str(bajas)],
		["Daño infligido", str(roundi(dano))],
		["Golpes críticos", str(criticos)],
		["Dinero ganado", "¥ %d" % maxi(Partida.dinero - _dinero_inicial, 0)],
		["Veces derribado", str(derribos)],
	]


func _al_superar_arena() -> void:
	_superada = true
	Dialogos.disparar("arena_superada")
	await get_tree().create_timer(espera_escena_final).timeout
	if Dialogos.iniciar_escena("final"):
		await Dialogos.escena_terminada
	if mostrar_resumen:
		var anterior := Partida.mejor_tiempo(mision)
		var record := Partida.registrar_mision(mision, tiempo) and anterior >= 0.0
		var resumen: ResumenMision = RESUMEN.instantiate()
		add_child(resumen)
		resumen.mostrar(estadisticas(), record)
		await resumen.continuar
	if escena_al_terminar != "":
		get_tree().change_scene_to_file(escena_al_terminar)
