# Modelos 3D

El compañero y los enemigos usan formas provisionales (cápsulas, esferas y cajas) hasta que reciben un modelo 3D. La carga la hace `componentes/modelo_externo.gd`.

## Dónde va el modelo

Hay dos formas; la primera tiene prioridad:

1. **Carpeta local** `modelos/locales/<id>.glb`. Esta carpeta no se sube al repositorio y queda fuera de los ejecutables exportados, así que sirve para pruebas privadas.
2. **Campo `modelo`** del recurso de datos: una escena o un `.glb` dentro del proyecto.

Si no hay ninguno, se ven las formas provisionales.

Los enemigos ya tienen modelos propios en `modelos/enemigos/`, generados por código con `componentes/mallas.gd` (superficies de revolución, tubos, láminas, extrusiones y rocas) y con sus animaciones `reposo` y `caminar`. Un `.glb` en la carpeta local los reemplaza.

| Entidad | `<id>` | Recurso de datos |
| --- | --- | --- |
| Compañero | `mika`, `yuu` (campo `id`) | `datos/companero/*.tres` |
| Enemigos | nombre del archivo de datos: `vampiro_soldado`, `vampiro_tirador`, `jinete_pequeno`, `jinete_grande`, `jinete_colosal`, `noble_vampiro` | `datos/enemigos/*.tres` |

Al cargar un modelo se ocultan las formas `Cuerpo`, `Cabeza`, `Ojos`, `Capa` y las patas. Se conservan el arma del vampiro tirador (de ella salen los disparos), el núcleo de los Jinetes (su punto débil visible) y las zonas de golpe, que siguen definiendo dónde entra el daño.

## Cómo se exporta desde Blender

- Escala en metros: el personaje mide unos **1,8 m** y tiene los pies en el origen.
- Mira hacia **−Y en Blender**, que al exportar a glTF queda como −Z en Godot (el frente del compañero).
- Formato **glTF binario (.glb)**, con «+Y arriba» activado y las animaciones incluidas.
- Pocos polígonos y colores planos: el contorno negro lo pone un efecto de pantalla, así que no hace falta ningún material especial.

## Animaciones del compañero

Los nombres de las acciones en Blender se copian tal cual. Si falta una, se usa la siguiente de la lista; si falta `reposo`, el modelo queda quieto.

| Animación | Cuándo | Si falta |
| --- | --- | --- |
| `reposo` | Quieto, sin enemigos | — |
| `caminar` | Sigue al jugador | `reposo` |
| `correr` | El jugador está lejos | `caminar` |
| `disparar` | Quieto y con un enemigo a la vista | `reposo` |
| `ayudar` | Levanta al jugador derribado | `reposo` |
| `derribado` | Sin vida, esperando que lo levanten | `reposo` (y el modelo se hunde un poco) |

`reposo`, `caminar` y `correr` conviene exportarlas en bucle (en Godot: importador → Animación → Bucle).

## Animaciones de los enemigos

| Animación | Cuándo | Si falta |
| --- | --- | --- |
| `reposo` | Quieto | — |
| `caminar` | En movimiento | `reposo` |
| `morir` | Al morir (además, el modelo se inclina hacia atrás) | — |

Los avisos de ataque (destello, temblor, inclinación) se aplican al nodo `Modelo` y funcionan con cualquier modelo.

El arma del compañero sigue saliendo del nodo `Mira`, a la altura del pecho, aunque el modelo tenga su propia arma.

## Decorado de las arenas

`arenas/decorado.gd` viste las arenas sin tocar su colisión ni su navegación: material de ruinas con texturas fotográficas CC0 de Poly Haven (`shaders/ruina.gdshader`, `texturas/`, créditos en `docs/creditos.md`) según el nombre de cada pieza CSG, escombros, losas, papeles, hierba, charcos, enredaderas, cables, polvo en el aire y luces que parpadean. Los árboles y rocas de CSG se vuelven invisibles (siguen chocando) y se dibujan con modelos generados. La misma `semilla` da siempre el mismo decorado.

## Renderizado

En PC se usa Forward+ (oclusión ambiental, luz rebotada y niebla volumétrica); en Android, Mobile, que ignora esos efectos sin dar error.
