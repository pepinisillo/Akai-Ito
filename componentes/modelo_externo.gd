class_name ModeloExterno
extends RefCounted
## Cambia las formas provisionales de una entidad por un modelo 3D.
##
## Orden de búsqueda: «res://modelos/locales/<id>.glb» (pruebas privadas, fuera
## del repositorio y de las exportaciones) y, si no existe, la escena indicada en
## los datos. Sin ninguno de los dos, se quedan las formas provisionales.

const CARPETA_LOCAL := "res://modelos/locales/"
## Formas provisionales que se ocultan al cargar un modelo. Los nodos con otro
## nombre (núcleo, marcas, zonas de golpe) se conservan. El arma del vampiro
## tirador se oculta, pero su marcador «Boca» sigue marcando de dónde sale el disparo.
const FORMAS_PROVISIONALES: Array[String] = [
	"Cuerpo", "Cabeza", "Ojos", "Capa", "Arma",
	"PataDelanteraI", "PataDelanteraD", "PataTraseraI", "PataTraseraD",
]


## Carga el modelo dentro de «contenedor» y devuelve su AnimationPlayer (o null).
static func cargar(contenedor: Node3D, id: String, escena: PackedScene) -> AnimationPlayer:
	var ruta := CARPETA_LOCAL + id + ".glb"
	if ResourceLoader.exists(ruta):
		escena = load(ruta) as PackedScene
	if escena == null:
		return null
	var instancia := escena.instantiate() as Node3D
	if instancia == null:
		push_warning("El modelo de %s no es un Node3D." % id)
		return null
	instancia.name = "Externo"
	contenedor.add_child(instancia)
	for forma in FORMAS_PROVISIONALES:
		var nodo := contenedor.get_node_or_null(forma) as Node3D
		if nodo:
			nodo.visible = false
	var animadores := instancia.find_children("*", "AnimationPlayer", true, false)
	return animadores[0] as AnimationPlayer if not animadores.is_empty() else null


## Reproduce la primera animación de la lista que exista en el modelo. Una
## animación sin repetición que ya terminó (como un tajo) se queda en su
## última pose y no vuelve a empezar mientras se siga pidiendo.
static func animar(animador: AnimationPlayer, nombres: Array[String], mezcla := 0.2) -> void:
	if animador == null:
		return
	for nombre in nombres:
		if animador.has_animation(nombre):
			if animador.assigned_animation != nombre:
				animador.play(nombre, mezcla)
			return
