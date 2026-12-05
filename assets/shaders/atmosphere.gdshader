// Scrapstead atmosphere (docs/graphics.md). A full-screen quad (the node
// "Atmosphere" of scenes/world/OutsideScenery.tscn) drawn over the opaque 3D
// image; it rebuilds each pixel's world position from the depth buffer:
// - cloud shadows: a drifting cloud layer, projected along the sun onto
//   ground, buildings and trees, darkens and cools what the sun lights
// - ground mist: a thin layer hugging the ground, thickest in the creek
//   valley; DayLighting sets `mist` (early mornings, rain) and its colour
// Works with the orthographic game camera and perspective views alike.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform sampler2D noise_clouds : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_large : hint_default_white, filter_linear_mipmap, repeat_enable;
// Share of the sky covered by clouds and how much light their shade takes.
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.42;
uniform float cloud_shadow : hint_range(0.0, 1.0) = 0.45;
// Cloud texture repeats per metre, drift in metres per second, layer height.
uniform float cloud_scale = 0.009;
uniform vec2 cloud_wind = vec2(1.5, 0.7);
uniform float cloud_height = 60.0;
// Direction the sunlight travels (DayLighting copies it from the sun).
uniform vec3 sun_direction = vec3(0.5, -0.82, -0.29);
uniform vec3 shade_tint = vec3(0.88, 0.93, 1.05);
// Ground mist: amount (0 = none), colour (linear, lit), layer height in metres.
uniform float mist : hint_range(0.0, 1.0) = 0.0;
uniform vec3 mist_colour = vec3(0.9, 0.92, 0.95);
uniform float mist_height = 0.35;
uniform float mist_density = 0.45;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec3 colour = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	if (depth > 0.000001) {
		vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
		view.xyz /= view.w;
		vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;

		// Cloud shadow: follow the sunbeam back up to the cloud layer.
		vec3 sun = normalize(sun_direction);
		float up = min(sun.y, -0.12);
		vec2 on_layer = world.xz + sun.xz * ((cloud_height - world.y) / up);
		vec2 uv = (on_layer - cloud_wind * TIME) * cloud_scale;
		float cloud = texture(noise_clouds, uv).r * 0.8 + texture(noise_clouds, uv * 2.7 + vec2(0.31, 0.57)).r * 0.2;
		float threshold = 1.0 - cloud_cover;
		float shade = smoothstep(threshold - 0.1, threshold + 0.12, cloud) * cloud_shadow;
		// Places already in shadow lose little more.
		float luma = dot(colour, vec3(0.2126, 0.7152, 0.0722));
		shade *= smoothstep(0.03, 0.3, luma);
		colour = mix(colour, colour * shade_tint * 0.55, shade);

		// Ground mist: optical depth of an exponential layer along the ray
		// from the surface up to the camera.
		if (mist > 0.001) {
			bool ortho = PROJECTION_MATRIX[3][3] > 0.5;
			vec3 to_camera = ortho ? INV_VIEW_MATRIX[2].xyz : normalize(INV_VIEW_MATRIX[3].xyz - world);
			float rise = max(to_camera.y, 0.08);
			float patches = 0.45 + 0.9 * texture(noise_large, world.xz * 0.025 + vec2(TIME * 0.004, TIME * 0.0025)).r;
			float tau = mist_density * patches * mist_height / rise * exp(-max(world.y, -0.3) / mist_height);
			float amount = (1.0 - exp(-tau)) * mist;
			colour = mix(colour, mist_colour, clamp(amount, 0.0, 0.8));
		}
	}
	ALBEDO = colour;
}
