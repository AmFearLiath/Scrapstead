shader_type canvas_item;
// Photo mode filters (docs/photo-mode.md, Phase 6 T5): a full-screen rect over
// the game that recolours what is under it. The picture is taken from the
// viewport, so the filter is part of the photo.
//   look 0 natural, 1 warm summer, 2 old photo (sepia, grain), 3 black and
//   white, 4 faded polaroid, 5 vivid
// `vignette` darkens the corners (0..1).

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform int look : hint_range(0, 5) = 0;
uniform float vignette : hint_range(0.0, 1.0) = 0.0;
uniform float grain : hint_range(0.0, 1.0) = 0.0;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 contrast(vec3 c, float amount) {
	return clamp((c - 0.5) * amount + 0.5, 0.0, 1.0);
}

vec3 saturate_by(vec3 c, float amount) {
	return clamp(mix(vec3(luma(c)), c, amount), 0.0, 1.0);
}

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float g = 0.0;
	if (look == 1) {
		// Warm summer: golden highlights, a touch more contrast.
		c = c * vec3(1.07, 1.0, 0.86);
		c = contrast(saturate_by(c, 1.1), 1.06);
	} else if (look == 2) {
		// Old photo: sepia, soft blacks, grain.
		float l = luma(c);
		c = mix(vec3(l), vec3(l * 1.08 + 0.04, l * 0.94 + 0.02, l * 0.72), 0.9);
		c = mix(vec3(0.1, 0.08, 0.06), vec3(0.98, 0.92, 0.8), c);
		g = 0.07;
	} else if (look == 3) {
		// Black and white with a little punch.
		c = contrast(vec3(luma(c)), 1.18);
		g = 0.03;
	} else if (look == 4) {
		// Faded polaroid: lifted blacks, cool shadows, warm highlights.
		float l = luma(c);
		c = saturate_by(c, 0.82);
		c = mix(c, c + vec3(-0.02, 0.03, 0.06), 1.0 - l);
		c = mix(c, c * vec3(1.06, 1.02, 0.9), l);
		c = mix(vec3(0.12, 0.13, 0.15), vec3(0.97, 0.95, 0.9), c);
		g = 0.025;
	} else if (look == 5) {
		// Vivid: rich colours.
		c = contrast(saturate_by(c, 1.35), 1.08);
	}
	if (grain > 0.0 || g > 0.0) {
		float n = hash(floor(FRAGCOORD.xy) + vec2(TIME * 61.0, TIME * 17.0)) - 0.5;
		c += n * max(grain, g);
	}
	if (vignette > 0.0) {
		vec2 d = SCREEN_UV - 0.5;
		float v = smoothstep(0.38, 0.85, length(d * vec2(1.25, 1.0)));
		c *= 1.0 - v * 0.65 * vignette;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
