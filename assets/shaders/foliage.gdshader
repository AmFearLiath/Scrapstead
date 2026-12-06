// Scrapstead foliage (docs/graphics.md): leaves, flowers, grass models and
// bark of the nature kit. Everything that grows sways in the same wind field,
// so trunks and crowns stay together; leaves also flutter. Light shines
// through leaves from behind (BACKLIGHT). Colours can be shifted per material
// (recolor, season) and per node (instance_tint) or per MultiMesh instance
// (INSTANCE_CUSTOM.rgb, when use_instance_custom is set).
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal_map = false;
uniform bool use_alpha = true;
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.45;
// Vertex colours of the kit carry ambient occlusion (0 = ignore them).
uniform float vertex_color_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
// Replaces the texture's hue: rgb = new colour, a = amount (0 = off). The
// texture's brightest channel drives the shading of the new colour.
uniform vec4 recolor : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// Seasonal shift towards this colour (a = amount), set by the landscape.
uniform vec4 season : source_color = vec4(0.85, 0.45, 0.12, 0.0);
uniform bool use_instance_custom = false;
instance uniform vec4 instance_tint : source_color = vec4(1.0);
// Wind: sway bends the whole plant (relative to sway_height), flutter shakes leaves.
uniform float wind_strength = 1.0;
uniform vec2 wind_direction = vec2(0.85, 0.4);
uniform float sway = 1.0;
uniform float sway_height = 1.0;
uniform float flutter = 0.0;
uniform float backlight : hint_range(0.0, 1.0) = 0.4;
// Darker towards the ground (0 = off), over bottom_shade_height metres.
uniform float bottom_shade : hint_range(0.0, 1.0) = 0.0;
uniform float bottom_shade_height = 1.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;
uniform float specular_value : hint_range(0.0, 1.0) = 0.3;

varying float v_height;
varying vec3 v_custom;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float height = max(VERTEX.y - origin.y, 0.0);
	float k = height / max(sway_height, 0.01);
	vec2 direction = normalize(wind_direction);
	float phase = dot(origin.xz, vec2(0.21, 0.17));
	// Gusts roll across the valley along the wind.
	float gust = 0.55 + 0.45 * sin(TIME * 0.5 - dot(origin.xz, direction) * 0.08);
	float bend = (0.65 + 0.35 * sin(TIME * 1.2 + phase)) * gust * wind_strength * sway;
	vec2 offset = direction * bend * k * k * 0.05 * sway_height;
	float shake = sin(TIME * 7.3 + dot(VERTEX, vec3(2.1, 1.7, 2.9))) * flutter * 0.025 * min(k, 1.0) * wind_strength * gust;
	VERTEX.xz += offset + vec2(shake, -shake * 0.7);
	VERTEX.y += shake * 0.5;
	v_height = height;
	v_custom = use_instance_custom ? INSTANCE_CUSTOM.rgb : vec3(1.0);
}

void fragment() {
	vec4 texel = texture(albedo_texture, UV);
	vec3 colour = texel.rgb;
	colour *= mix(vec3(1.0), COLOR.rgb, vertex_color_amount);
	if (recolor.a > 0.0) {
		float shade = max(max(texel.r, texel.g), texel.b);
		colour = mix(colour, recolor.rgb * shade * 1.25, recolor.a);
	}
	colour *= tint.rgb * instance_tint.rgb * v_custom;
	if (season.a > 0.0) {
		float luma = dot(colour, vec3(0.3, 0.59, 0.11));
		// Keep dark leaves bright enough to read as autumn colour, not as dead brown.
		colour = mix(colour, season.rgb * (0.5 + luma * 1.3), season.a);
	}
	if (bottom_shade > 0.0) {
		colour *= mix(1.0 - bottom_shade, 1.0, smoothstep(0.0, bottom_shade_height, v_height));
	}
	ALBEDO = colour;
	if (use_alpha) {
		ALPHA = texel.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	}
	if (use_normal_map) {
		NORMAL_MAP = texture(normal_texture, UV).rgb;
	}
	ROUGHNESS = roughness_value;
	SPECULAR = specular_value;
	BACKLIGHT = colour * backlight;
}
