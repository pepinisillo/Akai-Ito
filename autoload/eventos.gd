extends Node
## Señales globales del juego. Quien emite no necesita saber quién escucha:
## un enemigo avisa que murió y el botín, el HUD o los diálogos reaccionan
## por su cuenta.

signal enemigo_muerto(enemigo: Node3D, datos: DatosEnemigo)
signal arma_recogida(datos: DatosArma)
## Una bala acertó en una zona de golpe (para números de daño y sonido).
signal dano_infligido(posicion: Vector3, cantidad: float, critico: bool)

signal cuenta_atras_oleada(segundos: int, siguiente: int, total: int)
signal oleada_iniciada(numero: int, total: int)
signal enemigos_restantes(cantidad: int)
signal oleada_terminada(numero: int, total: int)
signal arena_superada
signal cuenta_atras_jefe(segundos: int)
signal jefe_aparecido(jefe: Node3D)
signal jefe_fase(fase: int)
signal jefe_derrotado

signal objetivo_vida(nombre: String, actual: float, maxima: float)
signal objetivo_en_peligro
signal objetivo_destruido
signal asedio_iniciado(duracion: float)
## Texto del objetivo de la misión en el HUD («Linternas encendidas: 8 / 12»).
signal objetivo_texto(texto: String)
signal linterna_apagada(linterna: Node3D)
signal linternas_apagadas
signal jefe_bloqueado
signal temporizador_mision(segundos: int)

signal habilidad_usada(nombre: String)
signal descontrol_iniciado
signal descontrol_terminado

signal jugador_derribado
signal jugador_levantado
signal companero_derribado
signal companero_levantado
signal companero_vida(nombre: String, actual: float, maxima: float, derribado: bool)
