// Scrapstead post processing (docs/graphics.md), drawn below the HUD:
// - miniature look: tilt-shift blur towards the top and bottom edge, a soft
//   disc blur (golden-angle taps) instead of plain mip levels
// - crisp focus band (light unsharp mask)
// - colour grading: split toning (cool shadows, warm highlights), contrast
//   and saturation
// - warm vignette and a whisper of film grain
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
// Half height of the sharp band around the screen centre (0..0.5).
uniform float focus_band : hint_range(0.0, 0.5) = 0.3;
// Blur radius at the edges, in screen heights.
uniform float blur_radius : hint_range(0.0, 0.03) = 0.0075;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.3;
uniform vec4 vignette_color : source_color = vec4(0.16, 0.1, 0.12, 1.0);
uniform vec3 shadow_tint = vec3(0.93, 0.98, 1.07);
uniform vec3 highlight_tint = vec3(1.04, 1.0, 0.94);
uniform float split_strength : hint_range(0.0, 1.0) = 0.7;
uniform float contrast : hint_range(0.5, 1.5) = 1.06;
uniform float saturation : hint_range(0.0, 2.0) = 1.06;
uniform float sharpen : hint_range(0.0, 1.0) = 0.3;
uniform float grain : hint_range(0.0, 0.1) = 0.018;

const float GOLDEN_ANGLE = 2.39996323;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 colour = textureLod(screen_texture, uv, 0.0).rgb;
	float distance_from_band = max(abs(uv.y - 0.5) - focus_band, 0.0) / (0.5 - focus_band);
	float blur = smoothstep(0.0, 1.0, distance_from_band);
	if (blur > 0.002) {
		vec2 aspect = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0);
		float radius = blur * blur_radius;
		float lod = blur * 1.5;
		vec3 sum = textureLod(screen_texture, uv, lod).rgb;
		float total = 1.0;
		for (int i = 1; i < 14; i++) {
			float r = sqrt(float(i) / 14.0) * radius;
			float a = float(i) * GOLDEN_ANGLE;
			vec2 offset = vec2(cos(a), sin(a)) * r * aspect;
			sum += textureLod(screen_texture, uv + offset, lod).rgb;
			total += 1.0;
		}
		colour = mix(colour, sum / total, smoothstep(0.0, 0.25, blur));
	} else if (sharpen > 0.0) {
		vec3 soft = textureLod(screen_texture, uv, 1.2).rgb;
		colour = max(colour + (colour - soft) * sharpen, vec3(0.0));
	}
	float luma = dot(colour, vec3(0.2126, 0.7152, 0.0722));
	vec3 tint = mix(shadow_tint, highlight_tint, smoothstep(0.08, 0.75, luma));
	colour *= mix(vec3(1.0), tint, split_strength);
	colour = (colour - 0.5) * contrast + 0.5;
	luma = dot(colour, vec3(0.2126, 0.7152, 0.0722));
	colour = mix(vec3(luma), colour, saturation);
	vec2 centered = uv - 0.5;
	float vignette = smoothstep(0.38, 0.9, length(centered * vec2(1.25, 1.0)));
	colour = mix(colour, colour * vignette_color.rgb * 2.2, vignette * vignette_strength);
	colour += (hash(uv * 977.0 + fract(TIME * 7.3)) - 0.5) * grain;
	COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
}
