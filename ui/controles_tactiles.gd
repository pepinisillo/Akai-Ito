class_name ControlesTactiles
extends CanvasLayer
## Controles para pantalla táctil (Android): palanca a la izquierda y botones a
## la derecha. Los botones son TouchScreenButton con su acción del Mapa de
## entrada, así que el resto del juego no cambia. Para mirar se arrastra el dedo
## por la mitad derecha de la pantalla (lo lee el jugador).
##
## Se muestran en dispositivos táctiles, o en PC si están activados en Opciones.

## Acciones de las que se quita el clic del mouse: con la pantalla táctil, cada
## toque también genera un clic y dispararía sin querer.
const ACCIONES_SIN_CLIC := ["disparar", "apuntar"]


static func activos() -> bool:
	return DisplayServer.is_touchscreen_available() or Opciones.controles_tactiles


func _ready() -> void:
	visible = activos()
	if visible:
		for accion in ACCIONES_SIN_CLIC:
			for evento in InputMap.action_get_events(accion):
				if evento is InputEventMouseButton:
					InputMap.action_erase_event(accion, evento)
