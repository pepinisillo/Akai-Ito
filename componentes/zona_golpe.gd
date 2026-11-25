class_name ZonaGolpe
extends Area3D
## Zona que recibe balas y pasa el daño, multiplicado, a un componente Salud.
##
## Va en la capa 5 (golpes). Una entidad puede tener varias: el cuerpo con
## multiplicador 1 y el punto débil con el multiplicador crítico. También aplica
## los efectos de bala que dependen del objetivo (Sol, Maldición).

@export var salud: Salud
@export var es_punto_debil := false
## La entidad lo fija desde sus datos en _ready().
@export var multiplicador := 1.0


## Devuelve el daño infligido (lo usa el efecto Sangre para curar).
func recibir_bala(dano: float, punto: Vector3, _direccion: Vector3, efecto: DatosEfecto = null) -> float:
	var total := dano * multiplicador
	if efecto and efecto.tipo == DatosEfecto.Tipo.SOL and owner and owner.is_in_group("vampiros"):
		total *= efecto.potencia
	salud.recibir_dano(total, es_punto_debil)
	Eventos.dano_infligido.emit(punto, total, es_punto_debil)
	if efecto and efecto.tipo == DatosEfecto.Tipo.MALDICION:
		salud.aplicar_dano_continuo(dano * efecto.potencia, efecto.duracion)
	return total


## Deja de recibir balas (por ejemplo, al morir la entidad).
func desactivar() -> void:
	set_deferred("collision_layer", 0)
