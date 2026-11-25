shader_type spatial;
// Material realista de las ruinas con texturas fotográficas (color, relieve y
// rugosidad), proyectadas en el espacio del mundo desde los tres ejes
// («triplanar»): no necesita UV y no se estira en paredes largas.
//
// Encima de la textura se añaden, con ruido:
//   - suciedad que oscurece la parte baja de las paredes,
//   - zonas mojadas (más oscuras y brillantes) en el suelo,
//   - musgo en las superficies que miran hacia arriba y al pie de las paredes.

uniform sampler2D textura_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Mapa normal en formato OpenGL; se decodifica a mano (sin sRGB).
uniform sampler2D textura_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D textura_rugosidad : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
// Metros que ocupa una repetición de la textura.
uniform float tamano = 2.0;
uniform vec4 tinte : source_color = vec4(1.0);
uniform float fuerza_relieve : hint_range(0.0, 2.0) = 1.0;
uniform vec4 color_musgo : source_color = vec4(0.2, 0.28, 0.14, 1.0);
uniform float musgo : hint_range(0.0, 1.0) = 0.3;
uniform float suciedad : hint_range(0.0, 1.0) = 0.5;
uniform float humedad : hint_range(0.0, 1.0) = 0.3;

varying vec3 posicion;
varying vec3 normal_mundo;

void vertex() {
	posicion = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 pesos(vec3 n) {
	vec3 w = pow(abs(n), vec3(6.0));
	return w / (w.x + w.y + w.z);
}

// Una función para el color (con conversión sRGB) y otra para los datos
// (rugosidad y ruido): Godot no deja mezclar texturas con ajustes distintos.
vec3 triplanar_color(vec3 p, vec3 w, float k) {
	return (texture(textura_color, p.zy * k) * w.x + texture(textura_color, p.xz * k) * w.y
		+ texture(textura_color, p.xy * k) * w.z).rgb;
}

float triplanar(sampler2D t, vec3 p, vec3 w, float k) {
	return texture(t, p.zy * k).r * w.x + texture(t, p.xz * k).r * w.y + texture(t, p.xy * k).r * w.z;
}

// Relieve triplanar con mezcla «whiteout»: cada proyección aporta su normal
// girada al eje correspondiente.
vec3 normal_triplanar(vec3 p, vec3 n, vec3 w, float k) {
	vec3 tx = texture(textura_normal, p.zy * k).xyz * 2.0 - 1.0;
	vec3 ty = texture(textura_normal, p.xz * k).xyz * 2.0 - 1.0;
	vec3 tz = texture(textura_normal, p.xy * k).xyz * 2.0 - 1.0;
	tx.xy *= fuerza_relieve;
	ty.xy *= fuerza_relieve;
	tz.xy *= fuerza_relieve;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}

void fragment() {
	vec3 n = normalize(normal_mundo);
	vec3 w = pesos(n);
	float k = 1.0 / tamano;

	vec3 color = triplanar_color(posicion, w, k) * tinte.rgb;
	float rugosidad = triplanar(textura_rugosidad, posicion, w, k);
	vec3 nw = normal_triplanar(posicion, n, w, k);

	float r1 = triplanar(ruido, posicion, w, 0.09);
	float r2 = triplanar(ruido, posicion, w, 0.41);
	float hacia_arriba = smoothstep(0.55, 0.9, n.y);

	// Suciedad abajo, en las paredes
	float abajo = 1.0 - smoothstep(0.0, 1.6, posicion.y);
	color *= 1.0 - abajo * suciedad * 0.5 * (1.0 - hacia_arriba) * (0.6 + r2 * 0.6);
	// Variación grande de tono para que no se note la repetición
	color *= mix(0.78, 1.12, r1);

	// Musgo
	float pie = (1.0 - smoothstep(0.0, 0.45, posicion.y)) * (1.0 - hacia_arriba);
	float zona = max(hacia_arriba * 0.6, pie) * musgo;
	float mancha = smoothstep(0.58 - zona * 0.45, 0.66 - zona * 0.45, r1 * 0.55 + r2 * 0.45) * step(0.01, zona);
	color = mix(color, color_musgo.rgb * (0.7 + r2 * 0.6), mancha);
	rugosidad = mix(rugosidad, 0.95, mancha);

	// Charcos y humedad en el suelo: más oscuro y casi espejo
	float mojado = smoothstep(0.62, 0.68, r1 + (r2 - 0.5) * 0.3) * hacia_arriba * humedad * (1.0 - mancha);
	color *= 1.0 - mojado * 0.45;
	rugosidad = mix(rugosidad, 0.08, mojado);
	nw = normalize(mix(nw, n, mojado * 0.8));

	ALBEDO = color;
	ROUGHNESS = rugosidad;
	SPECULAR = 0.4;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
