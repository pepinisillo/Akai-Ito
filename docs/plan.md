# Plan de desarrollo

## Decisiones

| Tema | Decisión |
| --- | --- |
| Cámara | Primera persona |
| Motor | Godot 4 (4.7) con GDScript |
| Plataforma | PC (Linux y Windows) primero; Android después |
| Primer personaje | Yuu, con Mika de compañero |
| Estructura | Oleadas en una arena para el prototipo; misiones cuando entra la historia |
| Compañero | Pelea junto al jugador con IA simple; no muere, se arrodilla y el jugador lo levanta |
| Voces | Solo texto; al final, voces genéricas generadas en local (Piper), sin imitar a ningún actor de voz real |

## Alcance del primer prototipo

El primer prototipo abarca los **pasos 0 a 7** del orden de construcción.

Incluye:
- Yuu en primera persona en una arena de bloques grises.
- Armas generadas al azar (tipo, partes, rareza, fabricante), botín en el suelo e inventario de 4 armas con comparación.
- 3 oleadas con vampiro soldado, vampiro tirador y Jinete pequeño.
- Asuramaru (modo demonio) y el medidor de posesión.
- Destello de disparo y sacudida de cámara básicos.

Queda para después: Mika como compañero, diálogos, jefe, contorno de cómic, historia, Mika jugable y niveles.

**Criterio de terminado:** unos 5 minutos de juego sin errores, las 3 oleadas superadas y al menos un cambio del arma inicial por una mejor obtenida como botín.

## Configuración del proyecto

- **Renderizador Mobile:** funciona en PC y es el de Android, así que no hace falta cambiarlo ni ajustar shaders más adelante.
- **Física Jolt** (incluida en Godot 4): más estable para personajes y raycasts.
- **Controles:** solo mediante acciones del Mapa de entrada, sin teclas fijas en el código. En Android, los botones táctiles disparan las mismas acciones.
- **Interfaz:** anclada a esquinas y bordes con contenedores, para adaptarse a cualquier pantalla.

### Acciones de entrada

`mover_adelante` · `mover_atras` · `mover_izquierda` · `mover_derecha` · `saltar` · `correr` · `agacharse` · `disparar` · `apuntar` · `recargar` · `habilidad` · `interactuar` (recoger arma, levantar al compañero) · `arma_1` a `arma_4` · `arma_siguiente` · `arma_anterior` · `pausa` · `avanzar_dialogo`

### Capas de física

| Capa | Uso |
| --- | --- |
| 1 `mundo` | Suelo, paredes, coberturas |
| 2 `jugador` | Cuerpo del jugador |
| 3 `companero` | Cuerpo del compañero |
| 4 `enemigos` | Cuerpos de enemigos (movimiento y choques) |
| 5 `golpes` | Zonas que reciben balas: cuerpo y punto débil |
| 6 `recogibles` | Armas, munición, viales y dinero en el suelo |

Las balas son raycasts que solo consultan `mundo` y `golpes`: nunca chocan con el cuerpo de movimiento de un enemigo, solo con sus zonas de daño.

## Datos

- **Números (armas, enemigos, habilidades, oleadas):** recursos de Godot (`.tres`). Son clases propias (`class_name DatosArma extends Resource`) editables en el Inspector con campos tipados; un nombre mal escrito produce un error visible, a diferencia de un JSON.
- **Diálogos:** JSON, uno por misión y por personaje jugable. Al ser mayormente texto, se editan con comodidad fuera de Godot y un script puede recorrerlos para generar voces.
- Los diálogos de la historia no forman parte del repositorio. El repositorio incluye `datos/dialogos/ejemplo.json` con texto de relleno, suficiente para probar el sistema.

### Reglas del generador de armas

- Orden: tipo → fabricante → una parte por ranura → rareza (sorteo por peso: 60 / 25 / 10 / 4 / 1) → efecto.
- Los modificadores de partes y fabricante se suman por estadística. **Positivo siempre es mejor**: +20 % de precisión reduce la dispersión, +20 % de recarga la acelera, +20 % de retroceso lo reduce.
- El multiplicador de rareza se aplica **solo al daño**.
- Las armas malditas siempre llevan Hambre (daño ×1,6; el coste de posesión por recarga se aplica desde el paso 7).
- Probabilidad de efecto: rara 35 %, épica y maldita 100 %. Forja de Sanguinem elige Sangre el 60 % de las veces que hay efecto.
- Al apuntar, la imagen se amplía según el zoom del arma y la dispersión se reduce a la mitad.

### Formato de un archivo de diálogos

```json
{
  "mision": "ejemplo",
  "jugador": "yuu",
  "lineas": [
    { "id": "inicio_01", "habla": "mika", "tipo": "escena", "escena": "inicio", "texto": "Línea de prueba.", "audio": null },
    { "id": "oleada2_01", "habla": "mika", "tipo": "flotante", "evento": "oleada_iniciada:2", "texto": "Línea de prueba.", "audio": null }
  ],
  "reacciones": {
    "arma_epica_recogida": [ { "habla": "mika", "texto": "Reacción de prueba." } ],
    "jugador_derribado":   [ { "habla": "mika", "texto": "Reacción de prueba." } ]
  }
}
```

`tipo` es `escena` (con `escena`: `inicio` o `final`) o `flotante` (con `evento`, se muestra una sola vez). Las reacciones se agrupan por evento; cada una es una línea o una lista de líneas encadenadas. `audio` vale `null` mientras no existan voces.

El juego busca `datos/dialogos/<misión>_<personaje>.json` y, si no existe, usa `ejemplo.json`.

## Estructura de carpetas, escenas y scripts

Una escena (`.tscn`) y un script (`.gd`) por entidad. Archivos en `snake_case`, clases en `PascalCase`.

```
res://
├── autoload/                    # Scripts globales (Proyecto → Autoload)
│   ├── eventos.gd               # Señales globales: enemigo_muerto, arma_recogida, jugador_derribado…
│   ├── partida.gd               # Estado de la partida: personaje elegido, dinero, nivel
│   ├── opciones.gd              # Sensibilidad, volumen, pantalla completa, controles táctiles
│   ├── sonido.gd                # Efectos y voces
│   └── dialogos.gd              # Carga el JSON de la misión y reparte líneas y reacciones (paso 9)
├── componentes/                 # Piezas reutilizables
│   ├── salud.gd / salud.tscn    # Vida, daño recibido, señal "murio": jugador, enemigos, compañero, objetivos
│   └── zona_golpe.gd            # Area3D que recibe balas con multiplicador (×1 cuerpo, ×2 punto débil)
├── datos/
│   ├── clases/
│   │   ├── datos_tipo_arma.gd   # Daño, cadencia, cargador, alcance, perdigones
│   │   ├── datos_modificador.gd # Estadística y porcentaje; positivo = mejor
│   │   ├── datos_parte_arma.gd  # Ranura (cuerpo, cañón…) y 1–2 modificadores
│   │   ├── datos_catalogo_armas.gd # Listas de todo lo que el generador combina
│   │   ├── datos_rareza.gd      # Nombre, color, multiplicador, probabilidad de efecto
│   │   ├── datos_efecto.gd      # Maldición, Sangre, Talismán, Sol, Hambre
│   │   ├── datos_fabricante.gd  # Modificadores de estilo y efectos frecuentes
│   │   ├── datos_arma.gd        # Arma ya generada: lo que guarda el inventario
│   │   ├── datos_enemigo.gd     # Vida, daño, velocidad, botín
│   │   ├── datos_enemigo_tirador.gd # Distancias, ráfaga, aviso y cobertura
│   │   ├── datos_enemigo_embestida.gd # Aviso, velocidad, daño y aturdimiento de la embestida
│   │   ├── datos_jefe.gd        # Fases, tajo, ráfaga e invocación del jefe
│   │   ├── datos_habilidad.gd   # Duración, enfriamiento, medidor y descontrol
│   │   ├── datos_companero.gd   # Seguir, combate y derribos del compañero
│   │   ├── datos_recogible.gd   # Munición, vial o dinero, con su modelo provisional
│   │   ├── datos_habilidad.gd   # Duración, enfriamiento, multiplicadores, medidor por uso
│   │   ├── datos_grupo_enemigos.gd # Escena, cantidad, retraso e intervalo
│   │   ├── datos_oleada.gd      # Grupos de una oleada
│   │   └── datos_oleadas.gd     # Oleadas de una arena, espera inicial y descanso
│   ├── armas/{tipos,partes,rarezas,efectos,fabricantes}/*.tres
│   ├── enemigos/*.tres
│   ├── habilidades/asuramaru.tres
│   ├── oleadas/*.tres
│   ├── progresion/progresion.tres + mejoras/*.tres   # Curva de niveles y árbol de habilidades
│   └── dialogos/ejemplo.json
├── sistemas/
│   ├── generador_armas.gd       # generar(catalogo, nivel) -> DatosArma: tipo, partes, rareza y efecto al azar
│   ├── gestor_botin.gd          # Nodo de cada arena: suelta armas cuando muere un enemigo
│   ├── director_arena.gd        # Carga los diálogos, abre las escenas de inicio y final, vuelve al menú
│   └── atraccion_linternas.gd   # Las linternas encendidas llaman enemigos; apagadas, desbloquean al jefe
├── entidades/
│   ├── jugador/jugador.tscn + jugador.gd              # CharacterBody3D, cámara, movimiento, inventario
│   ├── armas/arma.tscn + arma.gd                      # Disparo según un DatosArma: raycast, retroceso, recarga
│   ├── armas/botin_arma.tscn + botin_arma.gd          # Arma en el suelo con brillo del color de su rareza
│   ├── recogibles/recogible.tscn + recogible.gd       # Munición, vial de sangre, dinero
│   ├── habilidades/habilidad.gd                       # Base: medidor, estados y descontrol
│   ├── habilidades/asuramaru.gd                       # Yuu: modo demonio; la posesión baja sola
│   ├── habilidades/espada_vampirica.gd                # Mika: embestida que atraviesa; la sed sube sola
│   ├── enemigos/enemigo.gd                            # Base: vida, zonas, barra, destello, navegación, muerte
│   ├── enemigos/enemigo_cuerpo_a_cuerpo.gd            # Base: perseguir → preparar → golpear
│   ├── enemigos/vampiro_soldado.tscn + .gd
│   ├── enemigos/vampiro_tirador.tscn + .gd
│   ├── enemigos/jinete_pequeno.tscn + .gd
│   ├── enemigos/jinete_grande.tscn + .gd
│   ├── enemigos/noble_vampiro.tscn + .gd              # Jefe: fases, avisos con destello, tajo, ráfaga, invocación
│   ├── enemigos/proyectil_sangre.tscn + .gd           # Proyectil lento del jefe
│   ├── companero/companero.tscn + companero.gd        # Compañero con IA (paso 8)
│   ├── objetivos/objetivo_defensa.tscn + .gd          # Objeto con vida que hay que proteger (datos/objetivos/*.tres)
│   └── objetivos/linterna.tscn + .gd                  # Linterna que se apaga a balazos
│   (enemigos/jinete_colosal.tscn + .gd: jefe de la misión 2)
├── arenas/
│   ├── prueba/arena_prueba.tscn                       # Caja gris: coberturas, puntos de aparición, 3 oleadas
│   ├── mision_1/arena_mision_1.tscn                   # Pasillo subterráneo, entresuelo, cortina a defender
│   ├── mision_2/arena_mision_2.tscn                   # Patio de templo de noche con linternas
│   └── gestor_oleadas.gd                              # Lee un DatosOleada y hace aparecer enemigos
├── ui/
│   ├── menu_inicio.tscn + .gd         # «Akai Ito», subtítulo «Owari no Seraph»
│   ├── hud.tscn + hud.gd              # Vida, munición, posesión, oleada
│   ├── tarjeta_arma.tscn + .gd        # Estadísticas de un arma, con flechas verdes y rojas al comparar
│   ├── inventario.tscn + .gd          # Las 4 ranuras
│   ├── arbol_habilidades.tscn + .gd   # Árbol de mejoras (Tab), pausa el juego
│   ├── controles_tactiles.tscn + .gd  # Palanca y botones para pantalla táctil
│   ├── menu_pausa.tscn + .gd          # Pausa (Esc)
│   ├── panel_opciones.tscn + .gd      # Opciones, desde la pausa y desde el inicio
│   ├── joystick_virtual.gd            # Palanca que pulsa las acciones de movimiento
│   ├── numero_dano.tscn + .gd         # Número flotante al golpear
│   ├── chat_flotante.tscn + .gd       # Mensajes tipo celular (paso 9)
│   ├── burbuja_mundo.tscn + .gd       # Frase sobre la cabeza del compañero (paso 9)
│   └── escena_conversacion.tscn + .gd # Retratos grandes y burbujas (paso 9)
├── shaders/
│   ├── contorno.gdshader              # Contorno negro de pantalla, por diferencias de profundidad
│   └── barra_vida.gdshader            # Barra de vida flotante de los enemigos
├── sonidos/                           # Efectos generados por herramientas/generar_sonidos.py
└── herramientas/
    ├── generar_sonidos.py             # Sintetiza los efectos con ruido y ondas (sin bancos externos)
    └── generar_voces.py               # Voces de los diálogos con Piper
```

### Decisiones técnicas

- **`eventos.gd` como bus de señales:** el enemigo emite «murió» sin saber quién escucha; HUD, diálogos y botín reaccionan por separado. El sistema de reacciones se conecta sin modificar a los enemigos.
- **Componente `salud`:** una sola implementación compartida por todas las entidades con vida.
- **Balas con `intersect_ray`** en lugar de un nodo `RayCast3D`: la escopeta lanza 8 rayos con dispersión en el mismo cuadro, más sencillo con consultas directas al espacio de física.
- **Contorno de pantalla:** un rectángulo delante de la cámara compara la profundidad de cada píxel con la de sus vecinos y pinta de negro donde hay un salto. Un solo shader contornea todo, sin configurar cada material, y funciona en el renderizador Mobile.
- **Luz de cómic:** los materiales usan el modo toon integrado de Godot (`diffuse_mode = toon`), que da sombras en bandas y duras.

## Orden de construcción

Cada paso termina jugable y con su propio commit.

0. **Proyecto vacío:** Godot 4.7, renderizador Mobile, Jolt, acciones de entrada, capas de física, carpetas y `.gitignore` de Godot.
1. **Movimiento:** caminar, correr, saltar, agacharse y mirar con el mouse en una caja gris con rampas y coberturas.
2. **Disparo:** pistola fija con raycast, retroceso de cámara, recarga, munición en el HUD, destello y sacudida. Valores en un `.tres`.
3. **Enemigo:** vampiro soldado que persigue con `NavigationAgent3D`, ataca cuerpo a cuerpo, con barra de vida y punto débil (×2). Componentes `salud` y `zona_golpe`.
4. **Generador de armas:** clases de datos, recursos `.tres` con los valores de diseño y `generador_armas`. Los enemigos sueltan armas con el color de su rareza.
5. **Inventario:** 4 ranuras, cambio de arma y tarjeta de comparación entre el arma del suelo y la equipada.
6. **Oleadas:** arena de bloques grises, `gestor_oleadas` con 3 oleadas, vampiro tirador (se cubre) y Jinete pequeño (rodea). Munición, viales y dinero.
7. **Asuramaru:** modo demonio 8 s (daño ×1,5, velocidad ×1,3), posesión +30 que baja sola; con 100, el demonio toma el control unos segundos. → **Fin del primer prototipo.**
8. **Compañero:** sigue al jugador, dispara al enemigo más cercano, se arrodilla al caer y lo levanta con `interactuar`; también levanta al jugador.
9. **Diálogos:** chat flotante, burbujas en el mundo, reacciones por evento sin repetición y escenas de conversación, leídos de JSON.
10. **Aspecto y sensación:** contorno de pantalla, materiales toon, números de daño y sonidos propios generados por script.
11. **Jefe:** Jinete grande y noble vampiro con fases y ataques anunciados con destello.
12. **Misión 1 completa:** menú de inicio, arena propia, objetivo de defensa que los enemigos prefieren atacar (si cae, derrota), 3 oleadas, jefe y asedio final con cuenta atrás hasta la llegada del transporte; escena de inicio, reacciones y escena final, y vuelta al menú.
13. **Mika jugable:** espada vampírica (embestida que atraviesa, daña y cura), sed que sube sola y baja con viales, frenesí al máximo; Yuu de compañero con la misma escena y otros datos; elección de personaje en el menú.
14. **Nivel y árbol de habilidades:** experiencia por enemigo, un punto por nivel, árbol de 6 mejoras en dos ramas (Cuerpo y Armas) con requisitos, abierto con Tab; progreso guardado en `user://partida.json` y botón para reiniciarlo en el menú.
15. **Misión 2:** patio de templo de noche con 12 linternas que atraen Jinetes mientras siguen encendidas y se apagan a balazos; el Jinete colosal (pisotón anunciado con un anillo y esquivable saltando, embestida, crías) solo aparece con todas apagadas y las oleadas superadas. Menú con selector de personaje.
16. **Voces:** `herramientas/generar_voces.py` genera un WAV por línea con Piper (un modelo genérico por personaje, nunca voces de actores reales), salta las pistas sin escribir y anota la ruta en el campo `audio`. El juego reproduce la voz en escenas, mensajes y reacciones. La carpeta `voces/` no forma parte del repositorio.
17. **Android:** palanca virtual, botones táctiles con sus acciones y giro de cámara arrastrando en la mitad derecha; aparecen en dispositivos táctiles o al activarlos en Opciones. Exportar requiere instalar en el editor la plantilla de exportación de Android y configurar el SDK.

18. **Menú de pausa y opciones:** Esc abre la pausa (continuar, opciones, volver al menú, salir). Opciones de sensibilidad, volumen, pantalla completa y controles táctiles, guardadas en `user://opciones.cfg` y accesibles también desde el menú de inicio.

19. **Exportación:** presets de Linux, Windows y Android en `export_presets.cfg` e ícono propio del juego.

20. **Resumen de misión:** al superar una misión, pantalla con tiempo, enemigos derrotados, daño, críticos, dinero ganado y derribos. El mejor tiempo de cada misión se guarda por personaje y el menú lo muestra con una marca.

21. **Máquina expendedora:** una por arena. Vende tres armas generadas (precio según rareza y nivel, en `datos/tiendas/`), munición y viales, y compra el arma en la mano (nunca la última). Abre solo fuera del combate y renueva las armas al terminar cada oleada; si el inventario está lleno, el arma comprada cae delante de la máquina.

## Riesgos

- **IA de enemigos demasiado compleja:** cada enemigo es una máquina de estados pequeña (perseguir, atacar, cubrirse) en su propio script, sin árboles de comportamiento.
- **Armas con números absurdos:** el nodo `GestorBotin` de la arena de prueba tiene `armas_de_prueba`, que deja varias armas generadas en el suelo al empezar, y el generador acepta una semilla fija para reproducir una misma tanda.
- **Crecimiento del alcance:** las ideas nuevas se anotan en «Para después» y no entran en el paso en curso.

## Para después

- Modelos y animaciones propios para personajes, enemigos y armas (hoy son formas básicas).
- Retratos e íconos dibujados para los diálogos (hoy son paneles con la inicial).
- Exportar ejecutables: los presets de Linux, Windows y Android están en `export_presets.cfg`; faltan las plantillas de exportación de Godot 4.7.2 y, para Android, el SDK y una clave de firma.
- Más misiones y, cuando la historia de Yuu y Mika esté terminada, otros personajes jugables.
