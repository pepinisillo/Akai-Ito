class_name DatosHabilidad
extends Resource
## Habilidad especial con medidor (posesión del demonio o sed del vampiro).

@export var nombre := "Habilidad"
## Nombre y color del medidor en el HUD.
@export var nombre_medidor := "Posesión"
@export var color_medidor := Color(0.45, 0.15, 0.6)
## Texto del HUD durante el descontrol.
@export var texto_descontrol := "¡Pierdes el control!"

@export_group("Uso")
## Segundos que dura activa.
@export var duracion := 8.0
## Segundos de espera tras terminar antes de poder usarla otra vez.
@export var enfriamiento := 15.0
@export var multiplicador_dano := 1.5
@export var multiplicador_velocidad := 1.3

@export_group("Medidor")
@export var medidor_maximo := 100.0
## Cuánto sube el medidor con cada uso.
@export var medidor_por_uso := 30.0
## Cuánto baja por segundo, tras «retraso_bajada» segundos sin subir.
@export var bajada_por_segundo := 2.5
@export var retraso_bajada := 2.0
## Cuánto sube solo por segundo (la sed). 0 = no sube solo.
@export var subida_por_segundo := 0.0
## Cuánto baja con cada vial de sangre recogido. 0 = los viales no lo cambian.
@export var reduccion_por_vial := 0.0

@export_group("Descontrol (medidor al máximo)")
@export var duracion_descontrol := 5.0
@export var multiplicador_dano_descontrol := 2.0
@export var multiplicador_velocidad_descontrol := 1.4
## Fracción del control que conserva el jugador (mouse y movimiento).
@export_range(0.0, 1.0) var control_en_descontrol := 0.35
## Rapidez con la que el demonio gira la cámara hacia el enemigo.
@export var giro_descontrol := 4.0
## Ángulo, en grados, dentro del cual el demonio dispara solo.
@export var angulo_disparo_descontrol := 6.0
## Valor del medidor al terminar el descontrol.
@export var medidor_tras_descontrol := 40.0
