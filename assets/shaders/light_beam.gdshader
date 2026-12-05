// Scrapstead light beam (docs/graphics.md): the visible cone of a spot light
// at night, as if it shone through a little dust and mist. Additive, so it
// only brightens; fades towards its end, at its silhouette and where it meets
// the ground (soft intersection with the depth buffer). scripts/fx/LightBeam.gd
// builds the cone and sets `intensity` (0 by day, 1 at night).
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 colour : source_color = vec3(1.0, 0.84, 0.58);
uniform float strength = 0.22;
instance uniform float intensity = 0.0;
instance uniform float beam_length = 5.0;

varying float v_along;
varying vec3 v_view_position;

void vertex() {
	// CylinderMesh: +Y (narrow end) points back at the lamp.
	v_along = clamp(0.5 - VERTEX.y / beam_length, 0.0, 1.0);
	v_view_position = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float along = 1.0 - v_along;
	float alpha = facing * facing * along * along * intensity * strength;
	// Soft where the cone runs into the ground or a wall.
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 scene = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	scene.xyz /= scene.w;
	alpha *= clamp((v_view_position.z - scene.z) / 0.6, 0.0, 1.0);
	ALBEDO = colour;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
