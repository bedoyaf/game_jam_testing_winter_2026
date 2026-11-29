// The flat look for buildings: same parameters and window layout as Jaromir's
// assets/shaders/building_windows.gdshader (see there for the rules), with two-tone light,
// framed windows with sills, and a darker base.
// ArtStyle swaps it in when the game starts.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec3 wall_color : source_color = vec3(0.85, 0.4, 0.25);
uniform vec3 window_color : source_color = vec3(0.62, 0.85, 1.0);
uniform vec3 roof_color : source_color = vec3(0.79, 0.81, 0.84);
uniform float window_spacing = 2.0;
uniform float floor_height = 3.0;
uniform vec2 window_size = vec2(1.0, 1.6);
uniform float window_sill = 0.7;
uniform float ground_floor_height = 4.0;
uniform bool storefront = false;
uniform float window_variation : hint_range(0.0, 0.5) = 0.15;
uniform float shade_softness = 0.22;
// PLACEHOLDER look values, to be set by the team.
uniform vec3 frame_color : source_color = vec3(0.93, 0.9, 0.83);
uniform float frame_width = 0.09;
// Glass is this much darker than window_color, so windows read against pale walls.
uniform float glass_darkness = 0.3;
uniform float base_height = 0.5;

varying vec3 local_pos;
varying vec3 local_normal;
varying float world_y;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// 1.0 inside a band of half-width h around d = 0, anti-aliased over w (metres per pixel).
float band(float d, float h, float w) {
	return clamp((h - abs(d)) / max(w, 1e-4) + 0.5, 0.0, 1.0);
}

void fragment() {
	vec3 col = wall_color;
	if (local_normal.y > 0.5) {
		col = roof_color;
	} else if (abs(local_normal.y) < 0.5) {
		float u = abs(local_normal.x) > 0.5 ? local_pos.z : local_pos.x;
		float wu = fwidth(u);
		float wy = fwidth(world_y);
		float column = floor(u / window_spacing + 0.5);
		float du = u - column * window_spacing;
		float glass = 0.0;
		float frame = 0.0;
		float coverage = 0.0;
		float row = -1.0;
		float height_in_glass = 0.5;
		vec2 half_size = window_size * 0.5;
		if (world_y >= ground_floor_height) {
			float fy = world_y - ground_floor_height;
			row = floor(fy / floor_height);
			float dy = fy - row * floor_height - (window_sill + half_size.y);
			glass = band(du, half_size.x, wu) * band(dy, half_size.y, wy);
			frame = band(du, half_size.x + frame_width, wu) * band(dy, half_size.y + frame_width, wy);
			// Sill under the window and one bar across it.
			frame = max(frame, band(du, half_size.x + frame_width * 2.0, wu)
					* band(dy + half_size.y + frame_width * 1.5, frame_width, wy));
			glass *= 1.0 - band(dy - half_size.y * 0.2, frame_width * 0.3, wy);
			height_in_glass = dy / window_size.y + 0.5;
			coverage = (window_size.x / window_spacing) * (window_size.y / floor_height);
		} else if (storefront) {
			float glass_half_width = window_spacing * 0.5 - 0.15;
			glass = band(du, glass_half_width - frame_width * 0.5, wu) * band(world_y - 2.0, 1.4, wy);
			frame = band(world_y - 2.0, 1.4 + frame_width, wy);
			height_in_glass = (world_y - 0.6) / 2.8;
			coverage = glass_half_width * 2.0 / window_spacing;
		}
		// Far away, fade the pattern to its average colour to avoid shimmering.
		float lod = smoothstep(0.25, 0.6, max(wu, wy) / window_size.x);
		glass = mix(glass, coverage, lod);
		frame = mix(frame, coverage, lod);
		float random = hash(vec2(column, row) + round(local_normal.xz) * 7.0);
		float shade = 1.0 + (random - 0.5) * 2.0 * window_variation;
		vec3 pane = window_color * shade * (1.0 - glass_darkness);
		// Some windows have a blind pulled part of the way down.
		float blind = step(0.72, hash(vec2(row, column) + 3.7)) * step(1.0 - random * 0.8, height_in_glass);
		pane = mix(pane, frame_color * 0.9, blind * (1.0 - lod) * step(-0.5, row));
		col = mix(wall_color, frame_color, frame);
		col = mix(col, pane, glass);
		col *= mix(1.0, 0.82, 1.0 - smoothstep(base_height - wy, base_height + wy, world_y));
	}
	ALBEDO = col;
	ROUGHNESS = shade_softness;
}
