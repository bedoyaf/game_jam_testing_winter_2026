shader_type canvas_item;
// Makes a photo look printed on cheap newspaper: desaturated, warm, slightly faded.

uniform float desaturate : hint_range(0.0, 1.0) = 0.65;
uniform vec3 paper_tint : source_color = vec3(0.95, 0.91, 0.82);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float grey = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(c.rgb, vec3(grey), desaturate);
	col = mix(vec3(0.12), paper_tint, col);  // lift blacks, tint whites
	COLOR = vec4(col, c.a);
}
