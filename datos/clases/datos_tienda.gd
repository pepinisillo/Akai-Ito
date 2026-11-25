class_name DatosTienda
extends Resource
## Surtido y precios de la máquina expendedora.

@export var catalogo: DatosCatalogoArmas
## Armas a la venta; se renuevan al terminar cada oleada.
@export_range(1, 4) var armas_en_venta := 3
@export var nivel_armas := 1
## Precio base de un arma según el orden de su rareza:
## común, poco común, rara, épica, maldita.
@export var precio_por_rareza: Array[int] = [40, 70, 120, 200, 320]
## Aumento del precio por cada nivel del arma sobre el 1 (0,15 = +15 %).
@export var aumento_por_nivel := 0.15
## Fracción del precio de compra que se recibe al vender un arma.
@export_range(0.0, 1.0) var fraccion_venta := 0.3

@export_group("Consumibles")
@export var precio_municion := 15
## Fracción de la reserva máxima que repone una compra de munición.
@export_range(0.0, 1.0) var fraccion_municion := 0.5
@export var precio_vial := 20
@export var vial: DatosRecogible


func precio(arma: DatosArma) -> int:
	var orden := arma.rareza.orden if arma.rareza else 0
	var base: int = precio_por_rareza[clampi(orden, 0, precio_por_rareza.size() - 1)]
	return roundi(base * (1.0 + aumento_por_nivel * maxi(arma.nivel - 1, 0)))


func precio_venta(arma: DatosArma) -> int:
	return maxi(roundi(precio(arma) * fraccion_venta), 1)
