// Flat stylised sea: two blues, slow light bands and foam along the quay.
shader_type spatial;
render_mode diffuse_toon, specular_disabled, shadows_disabled;

// PLACEHOLDER look values, to be set by the team.
uniform vec3 shallow : source_color = vec3(0.5, 0.72, 0.7);
uniform vec3 deep : source_color = vec3(0.36, 0.56, 0.62);
uniform vec3 foam : source_color = vec3(0.93, 0.95, 0.9);
uniform float quay_z = 79.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float away = world.z - quay_z;
	vec3 color = mix(shallow, deep, smoothstep(0.0, 45.0, away));
	float wave = sin(world.x * 0.35 + sin(world.z * 0.5 + TIME * 0.6) * 1.6 + TIME * 0.25)
			* sin(world.z * 0.9 - TIME * 0.5 + sin(world.x * 0.21) * 2.0);
	// Thin glints that fade out in the distance, where they would shimmer.
	float near = 1.0 - smoothstep(30.0, 140.0, away);
	color = mix(color, foam, smoothstep(0.86, 0.9, wave) * 0.55 * near);
	float edge = 1.1 + 0.45 * sin(world.x * 0.8 + TIME) + 0.25 * sin(world.x * 2.1 - TIME * 1.3);
	color = mix(foam, color, smoothstep(edge - 0.12, edge + 0.12, away));
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
