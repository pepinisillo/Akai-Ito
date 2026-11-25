class_name DatosMejora
extends Resource
## Una mejora del árbol de habilidades. Cada rango suma «valor_por_rango» al efecto.

enum Efecto { VIDA_MAXIMA, VELOCIDAD, REGENERACION, DANO, RECARGA, MEDIDOR }

@export var id := "mejora"
@export var nombre := "Mejora"
## Texto con %s donde va el valor total del rango siguiente.
@export var descripcion := "+%s"
@export var efecto: Efecto
@export var valor_por_rango := 0.1
@export_range(1, 5) var rangos := 1
## Mejora que necesita al menos un rango antes (null: ninguna).
@export var requisito: DatosMejora
## Columna (0 o 1) y fila en el árbol.
@export var rama := 0
@export var fila := 0
## Si el valor se muestra como porcentaje en la descripción.
@export var es_porcentaje := true


func texto_valor(rango: int) -> String:
	var valor := valor_por_rango * rango
	return ("%d %%" % roundi(valor * 100.0)) if es_porcentaje else DatosArma.formato(valor)
