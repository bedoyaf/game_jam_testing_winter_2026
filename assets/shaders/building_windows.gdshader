// Procedural windows for low-poly building boxes (BoxMesh). Adds zero geometry:
// one box = one draw call, however many windows it shows.
//
// Rules for meshes using this shader (see scenes/city/prefabs/README.md):
// - Window columns are centred on the mesh's local X/Z = 0, so box width and depth
//   must be ODD multiples of window_spacing (2 m -> 6, 10, 14, 18, 22 ...) to keep
//   whole windows at the corners.
// - Floors are measured in world Y from 0 (street level), so stacked boxes line up.
//   Heights of ground_floor_height + n * floor_height avoid cut-off top windows.
// - Don't scale the MeshInstance3D; change the BoxMesh size instead.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 wall_color : source_color = vec3(0.85, 0.4, 0.25);
uniform vec3 window_color : source_color = vec3(0.62, 0.85, 1.0);
uniform vec3 roof_color : source_color = vec3(0.79, 0.81, 0.84);
uniform float window_spacing = 2.0;
uniform float floor_height = 3.0;
uniform vec2 window_size = vec2(1.0, 1.6);
uniform float window_sill = 0.7;
// No regular windows below this world height (ground floor).
uniform float ground_floor_height = 4.0;
// Large shop windows on the ground floor (0.6 m - 3.4 m).
uniform bool storefront = false;
// Random brightness difference between individual windows.
uniform float window_variation : hint_range(0.0, 0.5) = 0.15;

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
		float mask = 0.0;
		float coverage = 0.0;
		float row = -1.0;
		if (world_y >= ground_floor_height) {
			float fy = world_y - ground_floor_height;
			row = floor(fy / floor_height);
			float dy = fy - row * floor_height - (window_sill + window_size.y * 0.5);
			mask = band(du, window_size.x * 0.5, wu) * band(dy, window_size.y * 0.5, wy);
			coverage = (window_size.x / window_spacing) * (window_size.y / floor_height);
		} else if (storefront) {
			float glass_half_width = window_spacing * 0.5 - 0.15;
			mask = band(du, glass_half_width, wu) * band(world_y - 2.0, 1.4, wy);
			coverage = glass_half_width * 2.0 / window_spacing;
		}
		// Far away, fade the pattern to its average colour to avoid shimmering.
		float lod = smoothstep(0.25, 0.6, max(wu, wy) / window_size.x);
		mask = mix(mask, coverage, lod);
		float shade = 1.0 + (hash(vec2(column, row) + round(local_normal.xz) * 7.0) - 0.5) * 2.0 * window_variation;
		col = mix(wall_color, window_color * shade, mask);
	}
	ALBEDO = col;
}
