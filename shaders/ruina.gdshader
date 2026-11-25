shader_type spatial;
// Material de las ruinas, calculado en el espacio del mundo (no necesita UV):
// sirve igual para una pared de 2 m que para una de 60 m.
//
// Capas, de abajo arriba:
//   1. Patrón: liso (concreto), ladrillo o baldosa.
//   2. Manchas de humedad y grietas, con ruido.
//   3. Suciedad que oscurece la parte baja de las paredes.
//   4. Musgo en las superficies que miran hacia arriba y al pie de las paredes.
render_mode diffuse_toon, specular_toon;

uniform vec4 color_base : source_color = vec4(0.46, 0.46, 0.45, 1.0);
uniform vec4 color_junta : source_color = vec4(0.25, 0.25, 0.26, 1.0);
uniform vec4 color_musgo : source_color = vec4(0.24, 0.32, 0.2, 1.0);
// 0 = concreto liso, 1 = ladrillo, 2 = baldosa
uniform int patron = 0;
// Tamaño de una pieza (ladrillo o baldosa), en metros.
uniform float tamano = 0.5;
uniform float musgo : hint_range(0.0, 1.0) = 0.35;
uniform float suciedad : hint_range(0.0, 1.0) = 0.5;
uniform float grietas : hint_range(0.0, 1.0) = 0.5;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;

varying vec3 posicion;
varying vec3 normal_mundo;

void vertex() {
	posicion = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Ruido proyectado en los tres planos y mezclado según la normal.
float ruido_triplanar(vec3 p, vec3 n, float escala) {
	vec3 peso = pow(abs(n), vec3(4.0));
	peso /= (peso.x + peso.y + peso.z);
	return texture(ruido, p.zy * escala).r * peso.x
		+ texture(ruido, p.xz * escala).r * peso.y
		+ texture(ruido, p.xy * escala).r * peso.z;
}

void fragment() {
	vec3 n = normalize(normal_mundo);
	vec3 a = abs(n);
	// Coordenadas del plano dominante: el patrón no se estira en las esquinas.
	vec2 plano = a.y > max(a.x, a.z) ? posicion.xz : (a.x > a.z ? posicion.zy : posicion.xy);

	vec3 color = color_base.rgb;
	float junta = 0.0;
	if (patron == 1) {
		vec2 p = plano / vec2(tamano, tamano * 0.45);
		p.x += mod(floor(p.y), 2.0) * 0.5;
		vec2 celda = floor(p);
		vec2 f = fract(p);
		junta = 1.0 - step(0.06, f.x) * step(f.x, 0.96) * step(0.1, f.y) * step(f.y, 0.92);
		color *= 0.85 + azar(celda) * 0.3;
		color = mix(color, color * vec3(1.15, 0.85, 0.8), step(0.8, azar(celda + 7.0)));
	} else if (patron == 2) {
		vec2 p = plano / tamano;
		vec2 celda = floor(p);
		vec2 f = fract(p);
		junta = 1.0 - step(0.03, f.x) * step(f.x, 0.97) * step(0.03, f.y) * step(f.y, 0.97);
		color *= 0.88 + azar(celda) * 0.22;
		// Algunas baldosas rotas o que faltan
		color = mix(color, color_junta.rgb * 0.8, step(0.975, azar(celda + 3.1)));
	}
	color = mix(color, color_junta.rgb, junta);

	float r1 = ruido_triplanar(posicion, n, 0.11);
	float r2 = ruido_triplanar(posicion, n, 0.47);
	// Manchas de humedad
	color *= mix(1.0, 0.72 + r2 * 0.35, 0.8);
	color *= mix(0.8, 1.1, r1);
	// Grietas: líneas finas donde el ruido cruza un valor
	float grieta = 1.0 - smoothstep(0.0, 0.012, abs(r2 - 0.5));
	grieta *= step(0.55, r1) * grietas;
	color = mix(color, color_junta.rgb * 0.45, grieta);
	// Suciedad abajo
	float abajo = 1.0 - smoothstep(0.0, 1.4, posicion.y);
	color *= 1.0 - abajo * suciedad * 0.45 * (1.0 - step(0.7, n.y));
	// Musgo arriba y al pie de las paredes
	float hacia_arriba = smoothstep(0.55, 0.9, n.y);
	float pie = (1.0 - smoothstep(0.0, 0.35, posicion.y)) * (1.0 - hacia_arriba);
	float zona_musgo = max(hacia_arriba * 0.65, pie) * musgo;
	float mancha = smoothstep(0.55 - zona_musgo * 0.5, 0.62 - zona_musgo * 0.5, r1 * 0.6 + r2 * 0.4);
	color = mix(color, color_musgo.rgb * (0.8 + r2 * 0.4), mancha * step(0.01, zona_musgo));

	ALBEDO = color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
