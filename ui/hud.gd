class_name Hud
extends CanvasLayer
## Interfaz en pantalla: mira, vida, munición, inventario, tarjeta de botín y avisos.

const COLOR_NORMAL := Color(1, 1, 1)
const COLOR_VACIO := Color(0.9, 0.25, 0.2)
## Opacidad del destello rojo al recibir daño, y cuánto se desvanece por segundo.
const OPACIDAD_DANO := 0.35
const DESVANECER_DANO := 1.5
## Segundos que un anuncio grande queda en pantalla; el último medio segundo se desvanece.
const DURACION_ANUNCIO := 2.5
## Tono morado de pantalla con la habilidad activa y en descontrol.
const TONO_ACTIVA := 0.07
const TONO_DESCONTROL := 0.2
const ESCENA_NUMERO := preload("res://ui/numero_dano.tscn")

@onready var _cargador: Label = $Municion/Cargador
@onready var _reserva: Label = $Municion/Reserva
@onready var _aviso: Label = $AvisoRecarga
@onready var _vida: ProgressBar = $Vida
@onready var _texto_vida: Label = $Vida/Texto
@onready var _destello_dano: ColorRect = $DestelloDano
@onready var _derribado: Label = $Derribado
@onready var _tarjeta: TarjetaArma = $Tarjeta
@onready var _inventario: InventarioHud = $Inventario
@onready var _oleada_titulo: Label = $Oleadas/Titulo
@onready var _oleada_detalle: Label = $Oleadas/Detalle
@onready var _anuncio: Label = $Anuncio
@onready var _dinero: Label = $Dinero
@onready var _posesion: ProgressBar = $Posesion
@onready var _habilidad: Label = $Habilidad
@onready var _tono_demonio: ColorRect = $TonoDemonio
@onready var _accion: Control = $Accion
@onready var _accion_texto: Label = $Accion/Texto
@onready var _accion_progreso: ProgressBar = $Accion/Progreso
@onready var _companero: Control = $Companero
@onready var _companero_nombre: Label = $Companero/Nombre
@onready var _companero_vida: ProgressBar = $Companero/Vida
@onready var _chat: ChatFlotante = $Chat
@onready var _jefe: Control = $Jefe
@onready var _jefe_nombre: Label = $Jefe/Nombre
@onready var _jefe_vida: ProgressBar = $Jefe/Vida
@onready var _objetivo: Control = $Objetivo
@onready var _objetivo_nombre: Label = $Objetivo/Nombre
@onready var _objetivo_vida: ProgressBar = $Objetivo/Vida
@onready var _experiencia: ProgressBar = $Experiencia
@onready var _nivel: Label = $Nivel
@onready var _objetivo_texto: Label = $ObjetivoTexto

var _anuncio_restante := 0.0


func _ready() -> void:
	_aviso.visible = false
	_derribado.visible = false
	_tarjeta.visible = false
	_destello_dano.color.a = 0.0
	_anuncio.modulate.a = 0.0
	_tono_demonio.color.a = 0.0
	_accion.visible = false
	_companero.visible = false
	Eventos.companero_vida.connect(mostrar_companero)
	Eventos.dano_infligido.connect(_al_infligir_dano)
	Eventos.cuenta_atras_jefe.connect(_al_contar_jefe)
	Eventos.jefe_aparecido.connect(_al_aparecer_jefe)
	Eventos.jefe_fase.connect(func(f: int) -> void: anunciar("Fase %d" % f))
	Eventos.jefe_derrotado.connect(func() -> void: _jefe.visible = false)
	_jefe.visible = false
	_objetivo.visible = false
	Eventos.objetivo_vida.connect(_al_cambiar_objetivo)
	Eventos.objetivo_en_peligro.connect(anunciar.bind("¡Protege la cortina!"))
	Eventos.asedio_iniciado.connect(func(_d: float) -> void: anunciar("¡Aguanta hasta que llegue el transporte!"))
	Eventos.temporizador_mision.connect(_al_contar_transporte)
	_objetivo_texto.text = ""
	Eventos.objetivo_texto.connect(func(texto: String) -> void: _objetivo_texto.text = texto)
	Eventos.jefe_bloqueado.connect(anunciar.bind("Apaga todas las linternas"))
	Eventos.linternas_apagadas.connect(anunciar.bind("Linternas apagadas"))
	Partida.experiencia_cambiada.connect(mostrar_experiencia)
	Partida.nivel_subido.connect(func(n: int) -> void:
		anunciar("¡Nivel %d!  [%s] Árbol de habilidades" % [n, _tecla_de("arbol_habilidades")]))
	Partida.mejoras_cambiadas.connect(func() -> void:
		mostrar_experiencia(Partida.experiencia, Partida.experiencia_necesaria(), Partida.nivel))
	mostrar_experiencia(Partida.experiencia, Partida.experiencia_necesaria(), Partida.nivel)
	Dialogos.mensaje.connect(func(habla: String, texto: String) -> void:
		_chat.agregar(Dialogos.nombre_de(habla), Dialogos.color_de(habla), texto))
	_oleada_titulo.text = ""
	_oleada_detalle.text = ""
	Eventos.cuenta_atras_oleada.connect(_al_contar_oleada)
	Eventos.oleada_iniciada.connect(_al_iniciar_oleada)
	Eventos.enemigos_restantes.connect(_al_cambiar_restantes)
	Eventos.oleada_terminada.connect(_al_terminar_oleada)
	Eventos.arena_superada.connect(_al_superar_arena)
	Partida.dinero_cambiado.connect(mostrar_dinero)
	mostrar_dinero(Partida.dinero)


func _process(delta: float) -> void:
	_destello_dano.color.a = maxf(_destello_dano.color.a - DESVANECER_DANO * delta, 0.0)
	if _anuncio_restante > 0.0:
		_anuncio_restante -= delta
		_anuncio.modulate.a = clampf(_anuncio_restante / 0.5, 0.0, 1.0)


func mostrar_posesion(valor: float, maximo: float) -> void:
	_posesion.max_value = maximo
	_posesion.value = valor


func configurar_medidor(nombre: String, color: Color) -> void:
	$Posesion/TextoPosesion.text = nombre
	var relleno := (_posesion.get_theme_stylebox("fill") as StyleBoxFlat).duplicate() as StyleBoxFlat
	relleno.bg_color = color
	_posesion.add_theme_stylebox_override("fill", relleno)


func mostrar_habilidad(datos: DatosHabilidad, estado: Habilidad.Estado, restante: float, tecla: String) -> void:
	var E := Habilidad.Estado
	var nombre := datos.nombre
	var tono := 0.0
	match estado:
		E.LISTA:
			_habilidad.text = "[%s] %s · Lista" % [tecla, nombre]
			_habilidad.modulate = Color(0.85, 0.7, 1.0)
		E.ACTIVA:
			_habilidad.text = "%s · Activo %d s" % [nombre, ceili(restante)]
			_habilidad.modulate = Color(0.75, 0.45, 1.0)
			tono = TONO_ACTIVA
		E.ENFRIAMIENTO:
			_habilidad.text = "%s · %d s" % [nombre, ceili(restante)]
			_habilidad.modulate = Color(0.6, 0.6, 0.6)
		E.DESCONTROL:
			_habilidad.text = "%s %d s" % [datos.texto_descontrol, ceili(restante)]
			_habilidad.modulate = Color(0.9, 0.3, 1.0)
			# Pulso: el tono sube y baja dos veces por segundo.
			tono = TONO_DESCONTROL * (0.75 + 0.25 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0))
	_tono_demonio.color.a = tono


func mostrar_experiencia(experiencia: int, necesaria: int, nivel: int) -> void:
	_experiencia.max_value = necesaria
	_experiencia.value = experiencia
	_nivel.text = "Nivel %d" % nivel + ("  ·  %d punto(s)" % Partida.puntos if Partida.puntos > 0 else "")


func mostrar_dinero(total: int) -> void:
	_dinero.text = "¥ %d" % total


func anunciar(texto: String) -> void:
	_anuncio.text = texto
	_anuncio_restante = DURACION_ANUNCIO
	_anuncio.modulate.a = 1.0


func _al_contar_oleada(segundos: int, siguiente: int, total: int) -> void:
	_oleada_titulo.text = "Oleada %d / %d" % [siguiente, total]
	_oleada_detalle.text = "Empieza en %d" % segundos


func _al_iniciar_oleada(numero: int, total: int) -> void:
	_oleada_titulo.text = "Oleada %d / %d" % [numero, total]
	anunciar("Oleada %d" % numero)


func _al_cambiar_restantes(cantidad: int) -> void:
	_oleada_detalle.text = "Enemigos: %d" % cantidad


func _al_terminar_oleada(numero: int, total: int) -> void:
	if numero < total:
		anunciar("Oleada superada")


func _al_contar_jefe(segundos: int) -> void:
	_oleada_titulo.text = "Jefe"
	_oleada_detalle.text = "Aparece en %d" % segundos


func _al_aparecer_jefe(jefe: Node3D) -> void:
	var nombre: String = jefe.datos.nombre
	_oleada_titulo.text = "Jefe"
	_oleada_detalle.text = ""
	_jefe.visible = true
	_jefe_nombre.text = nombre
	var salud: Salud = jefe.get_node("Salud")
	_jefe_vida.max_value = salud.vida_maxima
	_jefe_vida.value = salud.actual
	salud.cambio.connect(func(actual: float, _m: float) -> void: _jefe_vida.value = actual)
	anunciar(nombre)


func _al_cambiar_objetivo(nombre: String, actual: float, maxima: float) -> void:
	_objetivo.visible = true
	_objetivo_nombre.text = nombre
	_objetivo_vida.max_value = maxima
	_objetivo_vida.value = actual


func _al_contar_transporte(segundos: int) -> void:
	_oleada_titulo.text = "Transporte"
	_oleada_detalle.text = "Llega en %d:%02d" % [segundos / 60, segundos % 60]


func _al_superar_arena() -> void:
	_oleada_titulo.text = "Arena superada"
	_oleada_detalle.text = ""
	anunciar("¡Arena superada!")


func mostrar_vida(actual: float, maxima: float) -> void:
	_vida.max_value = maxima
	_vida.value = actual
	_texto_vida.text = str(ceili(actual))


func mostrar_dano(_cantidad: float, _es_critico: bool) -> void:
	_destello_dano.color.a = OPACIDAD_DANO
	Sonido.reproducir("dano")


func _al_infligir_dano(posicion: Vector3, cantidad: float, critico: bool) -> void:
	var numero: NumeroDano = ESCENA_NUMERO.instantiate()
	get_tree().current_scene.add_child(numero)
	numero.global_position = posicion
	numero.mostrar(cantidad, critico)
	Sonido.reproducir("critico" if critico else "impacto", -6.0)


func mostrar_derribado(visible_ := true) -> void:
	_derribado.text = "Derribado"
	_derribado.visible = visible_


func mostrar_derrota() -> void:
	_derribado.text = "Derrota"
	_derribado.visible = true
	ocultar_accion()


## Indicación con barra de progreso (levantar al compañero, ser levantado).
func mostrar_accion(texto: String, progreso: float) -> void:
	_accion.visible = true
	_accion_texto.text = texto
	_accion_progreso.value = clampf(progreso, 0.0, 1.0)
	_accion_progreso.visible = progreso > 0.0


func ocultar_accion() -> void:
	_accion.visible = false


func mostrar_companero(nombre: String, actual: float, maxima: float, derribado: bool) -> void:
	_companero.visible = true
	_companero_nombre.text = "%s · Derribado" % nombre if derribado else nombre
	_companero_nombre.modulate = Color(1, 0.4, 0.35) if derribado else Color(0.45, 1, 0.6)
	_companero_vida.max_value = maxima
	_companero_vida.value = actual


func mostrar_municion(en_cargador: int, en_reserva: int) -> void:
	_cargador.text = str(en_cargador)
	_reserva.text = "/ %d" % en_reserva
	_cargador.modulate = COLOR_VACIO if en_cargador == 0 else COLOR_NORMAL


func mostrar_recarga(_duracion: float) -> void:
	_aviso.visible = true


func ocultar_recarga() -> void:
	_aviso.visible = false


func mostrar_inventario(armas: Array[DatosArma], activa: int) -> void:
	_inventario.mostrar(armas, activa)


## Tarjeta del arma que se mira en el suelo, comparada con la equipada. null la oculta.
func mostrar_botin(datos: DatosArma, equipada: DatosArma = null, hay_espacio := true) -> void:
	_tarjeta.visible = datos != null
	if datos == null:
		return
	var tecla := _tecla_de("interactuar")
	var indicacion := "[%s] Recoger" % tecla if hay_espacio \
		else "[%s] Cambiar por %s" % [tecla, equipada.nombre]
	_tarjeta.mostrar(datos, equipada, indicacion)


## Nombre de la primera tecla asignada a una acción del Mapa de entrada.
func _tecla_de(accion: String) -> String:
	for evento in InputMap.action_get_events(accion):
		if evento is InputEventKey:
			return evento.as_text_physical_keycode()
	return accion
