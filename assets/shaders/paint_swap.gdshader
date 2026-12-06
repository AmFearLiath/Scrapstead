shader_type spatial;
// Paint tool (docs/yard-decoration.md, Phase 6 T5): a new coat for a building
// whose model carries one baked texture. Texels close to the original wall
// colour (hue, and coloured enough) take the hue and saturation of `paint`;
// their lightness stays relative to the original, so rust, dirt, edges and
// the parts in other colours stay as they were.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
// The colour the walls were painted in (tools/blender palette).
uniform vec4 source : source_color = vec4(0.88, 0.66, 0.23, 1.0);
uniform vec4 paint : source_color = vec4(0.24, 0.54, 0.53, 1.0);
// How far (in hue, 0..1) a texel may be from the original and still be wall.
uniform float hue_width = 0.075;
// The albedo colour of the original material (multiplies the texture).
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness_value = 0.85;
uniform float metallic_value = 0.0;

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 base = texture(albedo_texture, UV) * tint;
	vec3 texel = rgb_to_hsv(base.rgb);
	vec3 from = rgb_to_hsv(source.rgb);
	vec3 to = rgb_to_hsv(paint.rgb);
	float distance = abs(texel.x - from.x);
	distance = min(distance, 1.0 - distance);
	float wall = (1.0 - smoothstep(hue_width * 0.55, hue_width, distance))
		* smoothstep(from.y * 0.35, from.y * 0.6, texel.y);
	// A fresh coat on old metal: a little duller than the colour on the tin.
	float value = clamp(texel.z / max(from.z, 0.04) * to.z * 0.93, 0.0, 1.0);
	float saturation = clamp(to.y * mix(1.0, texel.y / max(from.y, 0.04), 0.5) * 0.84, 0.0, 1.0);
	vec3 painted = hsv_to_rgb(vec3(to.x, saturation, value));
	ALBEDO = mix(base.rgb, painted, wall);
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
}
