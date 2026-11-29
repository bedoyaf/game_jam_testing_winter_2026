// Vertex-coloured leaves that sway in the wind. The higher up, the more they move.
shader_type spatial;
// Leaves are round and close together, so shadows on them only show as stripes.
render_mode diffuse_toon, specular_disabled, shadows_disabled;

uniform float shade_softness = 0.22;
// PLACEHOLDER look values, to be set by the team.
uniform float sway = 0.035;
uniform float speed = 1.4;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = TIME * speed + origin.x * 0.35 + origin.z * 0.27;
	float bend = max(VERTEX.y - 0.1, 0.0) * sway;
	VERTEX.x += (sin(phase) + 0.4 * sin(phase * 2.3 + VERTEX.y)) * bend;
	VERTEX.z += cos(phase * 0.8) * bend * 0.7;
}

void fragment() {
	// Vertex colours are sRGB, which is what the Compatibility renderer works in.
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = shade_softness;
}
