shader_type spatial;
// Contorno negro de cómic como efecto de pantalla.
//
// Va en un rectángulo que cubre toda la cámara. Para cada píxel compara la
// distancia a la cámara con la de sus vecinos: donde la diferencia es grande
// hay un borde (la silueta de un objeto contra lo que tiene detrás) y se pinta
// negro. Un solo shader contornea todo, sin configurar cada material.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D textura_profundidad : hint_depth_texture, filter_nearest;
uniform vec4 color_contorno : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// Grosor del contorno en píxeles.
uniform float grosor : hint_range(0.5, 4.0) = 1.5;
// Diferencia de distancia, relativa a la distancia del píxel, que cuenta como borde.
uniform float umbral : hint_range(0.005, 0.5) = 0.06;
// Más allá de esta distancia el contorno se desvanece, para no ensuciar el fondo.
uniform float distancia_maxima = 80.0;

void vertex() {
	// El rectángulo ocupa la pantalla entera, sin importar la cámara.
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distancia(vec2 uv, mat4 proyeccion_inversa) {
	float profundidad = texture(textura_profundidad, uv).r;
	vec4 vista = proyeccion_inversa * vec4(uv * 2.0 - 1.0, profundidad, 1.0);
	return -vista.z / vista.w;
}

void fragment() {
	vec2 paso = grosor / VIEWPORT_SIZE;
	float centro = distancia(SCREEN_UV, INV_PROJECTION_MATRIX);
	float izquierda = distancia(SCREEN_UV - vec2(paso.x, 0.0), INV_PROJECTION_MATRIX);
	float derecha = distancia(SCREEN_UV + vec2(paso.x, 0.0), INV_PROJECTION_MATRIX);
	float arriba = distancia(SCREEN_UV - vec2(0.0, paso.y), INV_PROJECTION_MATRIX);
	float abajo = distancia(SCREEN_UV + vec2(0.0, paso.y), INV_PROJECTION_MATRIX);

	// Solo cuenta el vecino más lejano: así la línea queda sobre el objeto cercano.
	float diferencia = max(max(izquierda, derecha), max(arriba, abajo)) - centro;
	float borde = step(umbral * centro, diferencia);
	float desvanecer = 1.0 - smoothstep(distancia_maxima * 0.7, distancia_maxima, centro);

	ALBEDO = color_contorno.rgb;
	ALPHA = borde * desvanecer * color_contorno.a;
}
