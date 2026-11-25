extends Node
## Opciones del jugador, guardadas en user://opciones.cfg.

signal cambiadas

const RUTA := "user://opciones.cfg"

## Multiplica la sensibilidad del mouse y del arrastre táctil.
var sensibilidad := 1.0
## Volumen general, de 0 a 1.
var volumen := 0.8
var pantalla_completa := false
## Muestra los controles táctiles aunque el dispositivo no tenga pantalla táctil.
var controles_tactiles := false


func _ready() -> void:
	cargar()
	aplicar()


func aplicar() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumen, 0.0001)))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED)
	cambiadas.emit()


func guardar() -> void:
	var archivo := ConfigFile.new()
	archivo.set_value("control", "sensibilidad", sensibilidad)
	archivo.set_value("control", "controles_tactiles", controles_tactiles)
	archivo.set_value("sonido", "volumen", volumen)
	archivo.set_value("pantalla", "pantalla_completa", pantalla_completa)
	archivo.save(RUTA)


func cargar() -> void:
	var archivo := ConfigFile.new()
	if archivo.load(RUTA) != OK:
		return
	sensibilidad = archivo.get_value("control", "sensibilidad", sensibilidad)
	controles_tactiles = archivo.get_value("control", "controles_tactiles", controles_tactiles)
	volumen = archivo.get_value("sonido", "volumen", volumen)
	pantalla_completa = archivo.get_value("pantalla", "pantalla_completa", pantalla_completa)
