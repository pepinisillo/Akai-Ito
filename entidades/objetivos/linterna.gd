class_name Linterna
extends Node3D
## Linterna roja que se apaga a balazos. Mientras está encendida atrae enemigos
## (lo gestiona AtraccionLinternas). Su zona de golpe está en la capa 5, así
## que las balas del jugador la dañan como a un enemigo.

const COLOR_APAGADA := Color(0.15, 0.13, 0.13)

@onready var _salud: Salud = $Salud
@onready var _farol: MeshInstance3D = $Modelo/Farol
@onready var _luz: OmniLight3D = $Luz

var encendida := true


func configurar(vida: float) -> void:
	_salud.configurar(vida)


func _ready() -> void:
	_salud.murio.connect(_apagar)


func _apagar() -> void:
	encendida = false
	$ZonaGolpe.desactivar()
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_APAGADA
	_farol.material_override = material
	_luz.visible = false
	Sonido.reproducir_en("impacto", global_position, 4.0)
	Eventos.linterna_apagada.emit(self)
