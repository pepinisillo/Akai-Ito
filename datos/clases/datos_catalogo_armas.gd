class_name DatosCatalogoArmas
extends Resource
## Todo lo que el generador puede combinar. Una lista explícita, en lugar de
## leer carpetas, funciona igual en el editor y en el juego exportado.

@export var tipos: Array[DatosTipoArma] = []
@export var partes: Array[DatosParteArma] = []
@export var rarezas: Array[DatosRareza] = []
@export var efectos: Array[DatosEfecto] = []
@export var fabricantes: Array[DatosFabricante] = []
## Daño extra por cada nivel de arma por encima de 1 (0,08 = +8 % por nivel).
@export var mejora_dano_por_nivel := 0.08
