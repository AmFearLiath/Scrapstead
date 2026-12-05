// Scrapstead grass and wild flowers (docs/graphics.md): blade clumps and
// small flowers grown by scripts/world/Landscape.gd as MultiMesh chunks.
// Colours follow the meadow of the terrain shader (same noise, same colours)
// so blades grow out of the ground without a seam: darker at the root,
// lighter and a little yellow at the tips. Wind rolls across the field in
// waves. Mesh conventions: UV.y = 0 root .. 1 tip, COLOR.r = random per
// blade, COLOR.g = 1 on flower heads (coloured by INSTANCE_CUSTOM.rgb),
// INSTANCE_CUSTOM.a = brightness variation of the instance.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

uniform sampler2D noise_large : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 grass_deep : source_color = vec4(0.22, 0.38, 0.11, 1.0);
uniform vec4 grass_light : source_color = vec4(0.38, 0.53, 0.16, 1.0);
uniform vec4 grass_dry : source_color = vec4(0.66, 0.6, 0.3, 1.0);
uniform vec4 tip_tint : source_color = vec4(1.12, 1.1, 0.88, 1.0);
uniform vec4 season : source_color = vec4(0.72, 0.62, 0.32, 0.0);
uniform float wind_strength = 1.0;
uniform vec2 wind_direction = vec2(0.85, 0.4);
uniform float root_shade : hint_range(0.0, 1.0) = 0.45;
uniform float backlight : hint_range(0.0, 1.0) = 0.55;
// Snow presses the grass down and whitens it (weather).
uniform float snow : hint_range(0.0, 1.0) = 0.0;

varying float v_t;
varying float v_flower;
varying vec3 v_base;
varying vec4 v_custom;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float t = UV.y;
	vec2 direction = normalize(wind_direction);
	float along = dot(origin.xz, direction);
	float wave = sin(along * 0.33 - TIME * 2.1) * 0.5 + 0.5;
	float gust = 0.5 + 0.5 * sin(TIME * 0.45 - along * 0.07);
	float shiver = sin(TIME * 4.3 + origin.x * 1.7 + origin.z * 2.3 + COLOR.r * 6.283) * 0.22;
	float bend = (0.25 + wave * 0.75 + shiver) * (0.35 + gust * 0.65) * wind_strength;
	float reach = t * t * (0.16 + 0.06 * COLOR.r);
	VERTEX.xz += direction * bend * reach;
	VERTEX.y -= bend * reach * 0.35 + snow * t * 0.12;
	v_t = t;
	v_flower = COLOR.g;
	v_custom = INSTANCE_CUSTOM;
	float n1 = texture(noise_large, origin.xz * 0.018).r;
	float n2 = texture(noise_large, origin.xz * 0.047 + vec2(0.31, 0.77)).r;
	vec3 base = mix(grass_deep.rgb, grass_light.rgb, smoothstep(0.28, 0.75, n1));
	base = mix(base, grass_dry.rgb, smoothstep(0.6, 0.82, n2) * 0.55);
	if (season.a > 0.0) {
		float luma = dot(base, vec3(0.3, 0.59, 0.11));
		base = mix(base, season.rgb * luma * 2.0, season.a * (0.6 + 0.4 * n2));
	}
	v_base = base;
	// Lit like the ground: normals lean towards the sky.
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
}

void fragment() {
	vec3 colour = v_base * (0.9 + 0.2 * v_custom.a);
	colour = mix(colour * (1.0 - root_shade), colour * tip_tint.rgb, smoothstep(0.0, 1.0, v_t));
	if (v_flower > 0.5) {
		colour = v_custom.rgb;
	}
	colour = mix(colour, vec3(0.9, 0.93, 0.97), snow * smoothstep(0.2, 0.9, v_t));
	ALBEDO = colour;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	BACKLIGHT = colour * backlight;
}
