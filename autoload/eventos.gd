extends Node
## Señales globales del juego. Quien emite no necesita saber quién escucha:
## un enemigo avisa que murió y el botín, el HUD o los diálogos reaccionan
## por su cuenta.

signal enemigo_muerto(enemigo: Node3D, datos: DatosEnemigo)
signal arma_recogida(datos: DatosArma)
