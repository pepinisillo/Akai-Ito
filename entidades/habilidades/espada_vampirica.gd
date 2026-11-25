class_name HabilidadEspadaVampirica
extends Habilidad
## Embestida de Mika: cruza en línea recta hacia donde mira, atravesando a los
## enemigos. Cada enemigo tocado recibe daño una vez y Mika se cura un poco.
## Su medidor es la sed: sube sola con el tiempo y baja con los viales.
##
## Durante la embestida el cuerpo deja de chocar con los enemigos (capa 4) y en
## cada cuadro una esfera alrededor del pecho busca zonas de golpe tocadas.

## Capa 4 (enemigos) en la máscara del cuerpo, y capa 5 (golpes) para la búsqueda.
const CAPA_ENEMIGOS := 4
## Velocidad horizontal que conserva al terminar: frena en seco, sin deslizarse.
const INERCIA_FINAL := 0.2
const MASCARA_GOLPES := 0b10000
const ALTURA_PECHO := 1.0

var _direccion := Vector3.ZERO
var _golpeados: Array[Node] = []
var _d: DatosHabilidadEmbestida


func _ready() -> void:
	_d = datos as DatosHabilidadEmbestida


func velocidad_forzada() -> Vector3:
	return _direccion * _d.velocidad_embestida if estado == Estado.ACTIVA else Vector3.ZERO


func _duracion_activa() -> float:
	return _d.duracion_embestida


func _al_usar() -> void:
	_direccion = -cuerpo.global_basis.z
	_direccion.y = 0.0
	_direccion = _direccion.normalized()
	_golpeados.clear()
	cuerpo.set_collision_mask_value(CAPA_ENEMIGOS, false)


func _al_terminar_activa() -> void:
	_direccion = Vector3.ZERO
	cuerpo.velocity.x *= INERCIA_FINAL
	cuerpo.velocity.z *= INERCIA_FINAL
	cuerpo.set_collision_mask_value(CAPA_ENEMIGOS, true)


func _procesar_activa(_delta: float) -> void:
	var esfera := SphereShape3D.new()
	esfera.radius = _d.radio_embestida
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = esfera
	consulta.transform = Transform3D(Basis.IDENTITY, cuerpo.global_position + Vector3(0.0, ALTURA_PECHO, 0.0))
	consulta.collision_mask = MASCARA_GOLPES
	consulta.collide_with_areas = true
	consulta.collide_with_bodies = false
	for resultado in cuerpo.get_world_3d().direct_space_state.intersect_shape(consulta, 32):
		var zona := resultado.collider as ZonaGolpe
		if zona == null or zona.owner == null or _golpeados.has(zona.owner):
			continue
		_golpeados.append(zona.owner)
		zona.recibir_bala(_d.dano_embestida, zona.global_position + Vector3(0.0, ALTURA_PECHO, 0.0), _direccion)
		if cuerpo.has_method("curar"):
			cuerpo.curar(_d.curacion_por_impacto)
