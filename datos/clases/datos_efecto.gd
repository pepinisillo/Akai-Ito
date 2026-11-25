class_name DatosEfecto
extends Resource
## Efecto especial de un arma.
##
## Significado de «potencia» según el tipo:
##   MALDICION: daño por segundo, como fracción del daño de la bala (durante «duracion»).
##   SANGRE: fracción del daño infligido que cura al tirador.
##   TALISMAN: número de rebotes de cada bala.
##   SOL: multiplicador de daño contra vampiros.
##   HAMBRE: multiplicador de daño del arma (el coste es «posesion_por_recarga»).

enum Tipo { MALDICION, SANGRE, TALISMAN, SOL, HAMBRE }

@export var nombre := "Efecto"
@export var tipo: Tipo
## Se añade al nombre del arma: «Escopeta Ichinose del Sol».
@export var sufijo := "del Efecto"
@export_multiline var descripcion := ""
@export var potencia := 1.0
@export var duracion := 0.0
## Posesión que suma cada recarga (solo Hambre; se aplica desde el paso 7).
@export var posesion_por_recarga := 0.0
## Solo puede aparecer en armas malditas.
@export var solo_malditas := false
