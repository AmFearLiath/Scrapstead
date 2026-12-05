// Scrapstead water (docs/graphics.md): the creek and the pond. One flat
// plane at water level lies under the whole valley; it shows only where the
// terrain dips below it. Opaque: the depth comes from the terrain height
// texture, so shallow edges show the muddy bed and a foam line, deep water
// turns dark green-blue. Ripples drift downstream and catch the sun.
shader_type spatial;
render_mode cull_back;

uniform vec4 world_rect = vec4(-30.0, -66.0, 140.0, 96.0);
uniform sampler2D terrain_extra : filter_linear, repeat_disable;
uniform sampler2D noise_detail : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_large : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float height_min = -1.0;
uniform float height_range = 6.0;
uniform float terrain_base = -0.02;
uniform vec4 shallow : source_color = vec4(0.3, 0.4, 0.27, 1.0);
uniform vec4 deep : source_color = vec4(0.06, 0.17, 0.17, 1.0);
uniform vec4 bed : source_color = vec4(0.34, 0.28, 0.2, 1.0);
uniform vec4 foam : source_color = vec4(0.86, 0.9, 0.88, 1.0);
uniform vec2 flow = vec2(1.0, 0.08);
uniform float flow_speed = 0.35;
uniform float ripple_strength : hint_range(0.0, 3.0) = 1.0;
// Rain makes rings and roughens the surface (weather).
uniform float rain : hint_range(0.0, 1.0) = 0.0;
// Colour of the sky, mirrored by the water (set by DayLighting every frame).
uniform vec3 sky_tint = vec3(0.5, 0.62, 0.8);
uniform float reflection : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 uv = (p - world_rect.xy) / world_rect.zw;
	float ground = terrain_base + textureLod(terrain_extra, uv, 0.0).r * height_range + height_min;
	float depth = max(world_position.y - ground, 0.0);
	vec2 drift = flow * TIME * flow_speed;
	float r1 = texture(noise_detail, p * 0.55 - drift * 0.6).r;
	float r2 = texture(noise_detail, p * 0.9 + drift.yx * 0.4 - drift * 0.9 + vec2(0.37, 0.61)).r;
	float r3 = texture(noise_detail, p * 2.6 - drift * 1.6 + vec2(0.11, 0.83)).r;
	float ripple = r1 * 0.45 + r2 * 0.35 + r3 * 0.2;

	float deepness = smoothstep(0.03, 0.32, depth);
	vec3 colour = mix(mix(bed.rgb, shallow.rgb, smoothstep(0.0, 0.08, depth)), deep.rgb, deepness);
	colour *= 0.92 + 0.16 * texture(noise_large, p * 0.05 + drift * 0.05).r;
	// Foam along the shore and on ripple crests in the current.
	float shore = smoothstep(0.07, 0.0, depth + (ripple - 0.5) * 0.05);
	float crests = smoothstep(0.7, 0.8, r3 * 0.6 + r1 * 0.4) * 0.35 * (1.0 - deepness * 0.5);
	float white = clamp(shore * 0.85 + crests, 0.0, 1.0);
	colour = mix(colour, foam.rgb, white);

	ALBEDO = colour;
	EMISSION = sky_tint * reflection * deepness * (1.0 - white) * (0.55 + 0.9 * smoothstep(0.45, 0.75, ripple));
	ROUGHNESS = mix(0.04 + rain * 0.18, 0.6, white);
	SPECULAR = 0.55;
	METALLIC = 0.0;
	float bump = (r1 * 0.5 + r2 * 0.35 + r3 * 0.25) * (1.0 + rain * 1.5);
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float hx = dFdx(bump);
	float hy = dFdy(bump);
	vec3 r_1 = cross(dpdy, NORMAL);
	vec3 r_2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r_1);
	vec3 gradient = sign(det) * (hx * r_1 + hy * r_2);
	NORMAL = normalize(abs(det) * NORMAL - gradient * ripple_strength * 0.05);
}
