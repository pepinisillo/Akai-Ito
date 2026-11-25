# Modelos 3D del compañero

El compañero usa formas provisionales (cápsula, esfera y caja) hasta que recibe un modelo 3D.

## Dónde va el modelo

Hay dos formas, en este orden:

1. **Campo `modelo`** del recurso del compañero (`datos/companero/mika.tres` o `yuu.tres`): una escena o un `.glb`.
2. **Carpeta local** `modelos/locales/<id>.glb`, donde `<id>` es el `id` del recurso (`mika`, `yuu`). Esta carpeta no se sube al repositorio y queda fuera de los ejecutables exportados, así que sirve para pruebas privadas.

Si no hay ninguno, se ven las formas provisionales.

## Cómo se exporta desde Blender

- Escala en metros: el personaje mide unos **1,8 m** y tiene los pies en el origen.
- Mira hacia **−Y en Blender**, que al exportar a glTF queda como −Z en Godot (el frente del compañero).
- Formato **glTF binario (.glb)**, con «+Y arriba» activado y las animaciones incluidas.
- Pocos polígonos y colores planos: el contorno negro lo pone un efecto de pantalla, así que no hace falta ningún material especial.

## Animaciones que se reconocen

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

El arma del compañero sigue saliendo del nodo `Mira`, a la altura del pecho, aunque el modelo tenga su propia arma.
