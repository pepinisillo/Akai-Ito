shader_type spatial;
// Barra de vida flotante: siempre mira a la cámara y se llena según «progreso».
// «progreso» es un parámetro por instancia: cada enemigo tiene su propio valor
// aunque todos compartan el mismo material.
render_mode unshaded, cull_disabled, shadows_disabled;

instance uniform float progreso : hint_range(0.0, 1.0) = 1.0;
uniform vec4 color_lleno : source_color = vec4(0.85, 0.12, 0.12, 1.0);
uniform vec4 color_vacio : source_color = vec4(0.12, 0.12, 0.12, 1.0);
uniform vec4 color_borde : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float grosor_borde = 0.08;

void vertex() {
	// Sustituye la rotación del nodo por la de la cámara (billboard).
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		MAIN_CAM_INV_VIEW_MATRIX[0],
		MAIN_CAM_INV_VIEW_MATRIX[1],
		MAIN_CAM_INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	// El borde vertical se escala con la proporción del quad (ancho 9 : alto 1).
	bool en_borde = UV.y < grosor_borde || UV.y > 1.0 - grosor_borde
		|| UV.x < grosor_borde / 9.0 || UV.x > 1.0 - grosor_borde / 9.0;
	if (en_borde) {
		ALBEDO = color_borde.rgb;
	} else {
		ALBEDO = UV.x < progreso ? color_lleno.rgb : color_vacio.rgb;
	}
}
