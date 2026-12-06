// Scrapstead ground (docs/graphics.md). One world-space shader for every
// ground surface, so the yard, Krull's land, paths and the valley around
// never show seams:
//   surface 0  yard: packed earth, dust, gravel, oil stains, grass creeping
//              in along the fence (yard_rect)
//   surface 1  meadow: grass in large patches, forest floor under trees,
//              flower specks, dirt road/forecourt with wheel ruts, mud at
//              the water
//   surface 2  gravel paths      surface 3  concrete
// The masks (tools/make_scenery.py) cover world_rect: terrain_mask R dirt,
// G grass, B wet (puddles > 0.8, banks, water), A flowers; terrain_extra
// R height, G ruts, B forest floor. With `displace` the mesh follows the
// height (the valley terrain); flat ground pieces leave it off.
// Weather (docs/weather.md): `wetness` darkens the ground and grows puddles,
// `raining` rings them, `leaves` strews fallen autumn leaves, `snow` covers
// the ground (less on the paths, which are walked clear).
shader_type spatial;
render_mode cull_back;

uniform vec4 world_rect = vec4(-30.0, -66.0, 140.0, 96.0);
uniform sampler2D terrain_mask : filter_linear, repeat_disable;
uniform sampler2D terrain_extra : filter_linear, repeat_disable;
uniform sampler2D noise_large : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_detail : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float height_min = -1.0;
uniform float height_range = 6.0;
uniform bool displace = false;
uniform int surface : hint_range(0, 3) = 1;
uniform vec4 yard_rect = vec4(0.0, -36.0, 48.0, 36.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.35;
uniform float brightness : hint_range(0.5, 1.5) = 1.0;
uniform float bump_strength : hint_range(0.0, 4.0) = 1.0;
// Seasonal tint of grass (rgb, a = amount): dry summer, autumn, snow.
uniform vec4 season : source_color = vec4(0.72, 0.62, 0.32, 0.0);
uniform float snow : hint_range(0.0, 1.0) = 0.0;
// Fallen leaves (autumn), 0 = none.
uniform float leaves : hint_range(0.0, 1.0) = 0.0;
// Rain falling right now: rings on the puddles.
uniform float raining : hint_range(0.0, 1.0) = 0.0;
// Colour of the sky, mirrored by puddles (set by DayLighting every frame).
uniform vec3 sky_tint = vec3(0.5, 0.62, 0.8);
uniform float reflection : hint_range(0.0, 1.0) = 0.28;

uniform vec4 grass_deep : source_color = vec4(0.22, 0.38, 0.11, 1.0);
uniform vec4 grass_light : source_color = vec4(0.38, 0.53, 0.16, 1.0);
uniform vec4 grass_dry : source_color = vec4(0.66, 0.6, 0.3, 1.0);
uniform vec4 forest_floor : source_color = vec4(0.25, 0.27, 0.13, 1.0);
uniform vec4 leaf_litter : source_color = vec4(0.47, 0.32, 0.16, 1.0);
uniform vec4 dirt_light : source_color = vec4(0.56, 0.47, 0.36, 1.0);
uniform vec4 dirt_dark : source_color = vec4(0.42, 0.35, 0.27, 1.0);
uniform vec4 mud : source_color = vec4(0.29, 0.23, 0.16, 1.0);
// The yard is a cool grey-brown, darker than the painted buildings on it.
uniform vec4 earth_light : source_color = vec4(0.47, 0.42, 0.36, 1.0);
uniform vec4 earth_dark : source_color = vec4(0.34, 0.3, 0.26, 1.0);
uniform vec4 dust : source_color = vec4(0.6, 0.56, 0.48, 1.0);
uniform vec4 rust : source_color = vec4(0.42, 0.28, 0.18, 1.0);
uniform vec4 gravel : source_color = vec4(0.56, 0.53, 0.49, 1.0);
uniform vec4 concrete : source_color = vec4(0.66, 0.64, 0.6, 1.0);
// Round pebbles on yard and dirt (cost: two 3x3 cell searches; off on "low").
uniform bool pebbles_enabled = true;
// Centre line of the old railway bed (OldYardTestController.RAIL_Z): rotten
// sleepers of the old line lie across it.
uniform float rail_z = -38.6;

varying vec3 world_position;

vec3 hash3(vec2 p) {
	vec3 q = vec3(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)), dot(p, vec2(419.2, 371.9)));
	return fract(sin(q) * 43758.5453);
}

// Scattered stones on a grid of `size` metres; `density` = share of cells
// with a stone (many small ones, a few big ones). `toward` is the horizontal
// direction to the camera: stones are painted lit on the far side and dark
// on the near side, so they read as lying on the ground whatever the sun
// does. Returns x = cover (anti-aliased, `pixel` = metres per screen pixel),
// y = shading -1 (near side) .. 1 (far side), z = random tone 0..1,
// w = soft contact shadow around the stone.
vec4 pebbles(vec2 p, float size, float density, vec2 toward, float pixel) {
	vec2 q = p / size;
	vec2 cell = floor(q);
	vec2 f = q - cell;
	float best = 9.0;
	vec2 best_d = vec2(0.0);
	float best_radius = 1.0;
	float best_tone = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec3 h = hash3(cell + o);
			if (h.z > density) {
				continue;
			}
			float radius = 0.07 + 0.19 * fract(h.z * 31.7) * fract(h.x * 3.3 + 0.5);
			vec2 d = f - (o + 0.25 + h.xy * 0.5);
			d *= vec2(0.75 + 0.5 * fract(h.x * 7.1), 0.75 + 0.5 * fract(h.y * 5.3));
			float nd = length(d) / radius;
			if (nd < best) {
				best = nd;
				best_d = d / radius;
				best_radius = radius;
				best_tone = fract(h.y * 13.7);
			}
		}
	}
	float aa = pixel / (size * best_radius);
	float cover = smoothstep(1.0 + aa, 1.0 - aa, best);
	float shade = clamp(-dot(best_d, toward), -1.0, 1.0);
	float halo = smoothstep(1.75, 1.0, best) * (1.0 - cover) * (0.55 + 0.45 * max(dot(normalize(best_d + 1e-4), toward), 0.0));
	// Stones smaller than about two pixels would only flicker.
	float fade = smoothstep(0.7, 1.6, 1.0 / aa);
	return vec4(cover * fade, shade, best_tone, halo * fade);
}

vec3 leaf_colour(float pick) {
	if (pick < 0.32) return vec3(0.8, 0.26, 0.04);
	if (pick < 0.52) return vec3(0.52, 0.11, 0.03);
	if (pick < 0.78) return vec3(0.86, 0.5, 0.06);
	return vec3(0.32, 0.15, 0.05);
}

// Fallen leaves on a grid of `size` metres; `density` = share of cells with
// a leaf, each one turned and coloured at random, with a darker midrib.
// Returns x = cover (anti-aliased), yzw = colour.
vec4 fallen_leaves(vec2 p, float size, float density, float pixel) {
	vec2 q = p / size;
	vec2 cell = floor(q);
	vec2 f = q - cell;
	vec4 best = vec4(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec3 h = hash3(cell + o + vec2(13.0, 71.0));
			if (h.z > density) {
				continue;
			}
			vec2 d = (f - (o + 0.2 + h.xy * 0.6)) * size;
			float angle = (h.x + h.y) * 6.2832;
			vec2 axis = vec2(cos(angle), sin(angle));
			vec2 l = vec2(dot(d, axis), dot(d, vec2(-axis.y, axis.x)));
			float half_length = 0.06 + 0.05 * fract(h.z * 23.1);
			float x = clamp(l.x / half_length, -1.0, 1.0);
			float half_width = half_length * 0.48 * (1.0 - x * x);
			float outside = max(abs(l.y) - half_width, abs(l.x) - half_length);
			float cover = smoothstep(pixel * 0.7, -pixel * 0.7, outside);
			if (cover > best.x) {
				float tone = 0.8 + 0.35 * fract(h.y * 9.7);
				float rib = smoothstep(pixel, 0.0, abs(l.y)) * 0.25;
				best = vec4(cover, leaf_colour(fract(h.x * 5.3 + h.y * 2.9)) * tone * (1.0 - rib));
			}
		}
	}
	return best;
}

// Rain drops hitting a puddle: rings widening and fading, one per cell of
// half a metre at a random phase.
float rain_rings(vec2 p, float pixel, float time) {
	vec2 q = p / 0.5;
	vec2 cell = floor(q);
	float ring = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec3 h = hash3(cell + o + vec2(41.0, 7.0));
			float t = fract(time * 0.9 + h.z);
			float r = length(q - cell - o - 0.2 - h.xy * 0.6) * 0.5;
			float width = 0.016 + pixel * 0.7;
			ring += smoothstep(width, 0.0, abs(r - t * 0.3)) * (1.0 - t) * (1.0 - t);
		}
	}
	return min(ring, 1.0);
}

float terrain_height(vec2 uv) {
	return textureLod(terrain_extra, uv, 0.0).r * height_range + height_min;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (displace) {
		vec2 uv = (world_position.xz - world_rect.xy) / world_rect.zw;
		vec2 texel = 1.0 / vec2(textureSize(terrain_extra, 0));
		float h = terrain_height(uv);
		float hx = terrain_height(uv + vec2(texel.x, 0.0)) - terrain_height(uv - vec2(texel.x, 0.0));
		float hz = terrain_height(uv + vec2(0.0, texel.y)) - terrain_height(uv - vec2(0.0, texel.y));
		vec2 step_size = 2.0 * texel * world_rect.zw;
		VERTEX.y += h;
		world_position.y += h;
		NORMAL = normalize(vec3(-hx / step_size.x, 1.0, -hz / step_size.y));
	}
}

vec3 flower_colour(float pick) {
	if (pick < 0.3) return vec3(0.95, 0.93, 0.86);
	if (pick < 0.55) return vec3(0.98, 0.82, 0.25);
	if (pick < 0.75) return vec3(0.66, 0.5, 0.9);
	if (pick < 0.9) return vec3(0.95, 0.55, 0.62);
	return vec3(0.55, 0.7, 0.98);
}

vec3 meadow_colour(vec2 p, float n1, float n2, float d1, float d2, vec4 mask, vec4 extra) {
	vec3 colour = mix(grass_deep.rgb, grass_light.rgb, smoothstep(0.28, 0.75, n1));
	colour = mix(colour, grass_dry.rgb, smoothstep(0.6, 0.82, n2) * 0.55);
	colour *= 0.88 + 0.22 * d1;
	colour = mix(colour, colour * 0.76, smoothstep(0.58, 0.74, d2) * 0.5);
	// Dense grass shades its own ground.
	colour *= mix(1.0, 0.8, mask.g);
	vec3 floor_colour = mix(forest_floor.rgb, leaf_litter.rgb, smoothstep(0.5, 0.72, d2) * 0.7);
	colour = mix(colour, floor_colour, extra.b * 0.85);
	float speck = smoothstep(0.8, 0.84, texture(noise_detail, p * 4.7 + vec2(0.21, 0.63)).r);
	float pick = texture(noise_large, p * 0.21 + vec2(0.17, 0.4)).r;
	colour = mix(colour, flower_colour(fract(pick * 3.7)), speck * smoothstep(0.1, 0.6, mask.a) * 0.85);
	if (season.a > 0.0) {
		float luma = dot(colour, vec3(0.3, 0.59, 0.11));
		colour = mix(colour, season.rgb * luma * 2.0, season.a * (0.6 + 0.4 * n2));
	}
	return colour;
}

// A stone painted onto `ground`: its own colour, lit on the far side, with a
// soft contact shadow. `stone` comes from pebbles().
vec3 lay_stone(vec3 ground, vec3 stone_colour, vec4 stone, float strength) {
	vec3 colour = mix(ground, ground * 0.62, stone.w * 0.7 * strength);
	vec3 lit = stone_colour * (0.9 + 0.24 * stone.y);
	return mix(colour, lit, stone.x * strength);
}

vec3 dirt_colour(vec2 p, float n1, float d1, float clods, vec4 extra, vec2 toward, float pixel, out float stones) {
	vec3 colour = mix(dirt_dark.rgb, dirt_light.rgb, smoothstep(0.3, 0.8, n1 * 0.6 + d1 * 0.4));
	colour *= 0.9 + 0.2 * clods;
	colour = mix(colour, colour * 0.7, extra.g);
	stones = 0.0;
	if (pebbles_enabled) {
		vec4 stone = pebbles(p, 0.5, 0.2 + 0.25 * clods, toward, pixel);
		colour = lay_stone(colour, mix(colour, gravel.rgb, 0.6) * (0.8 + 0.4 * stone.z), stone, 1.0);
		stones = stone.x;
	}
	return colour;
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 uv = (p - world_rect.xy) / world_rect.zw;
	vec4 mask = texture(terrain_mask, uv);
	vec4 extra = texture(terrain_extra, uv);
	float n1 = texture(noise_large, p * 0.018).r;
	float n2 = texture(noise_large, p * 0.047 + vec2(0.31, 0.77)).r;
	float d1 = texture(noise_detail, p * 0.35).r;
	float d2 = texture(noise_detail, p * 2.1 + vec2(0.5, 0.2)).r;
	float grain = texture(noise_detail, p * 6.3 + vec2(0.8, 0.1)).r;
	// Clods and dents of about a third of a metre: the finest relief that
	// still reads at the game's camera distance.
	float clods = texture(noise_detail, p * 0.12 + vec2(0.3, 0.6)).r;
	float pixel = max(length(fwidth(p)), 0.001);
	vec2 back = INV_VIEW_MATRIX[2].xz;
	vec2 toward = length(back) > 0.01 ? normalize(back) : vec2(-0.7071, 0.7071);
	vec3 colour;
	float roughness = 0.95;
	float bump = d2 * 0.35 + grain * 0.12 + clods * 0.6 + d1 * 0.3;
	float stones = 0.0;
	// Where people walk (the yard's trodden earth): snow turns to slush there.
	float trodden = 0.0;

	if (surface == 1) {
		vec3 grass = meadow_colour(p, n1, n2, d1, d2, mask, extra);
		vec3 dirt = dirt_colour(p, n1, d1, clods, extra, toward, pixel, stones);
		float dirt_amount = smoothstep(0.32, 0.62, mask.r + (d1 - 0.5) * 0.45);
		colour = mix(grass, dirt, dirt_amount);
		bump += stones * dirt_amount * 0.5 - extra.g * 0.5;
		float bank = smoothstep(0.3, 0.62, mask.b) * (1.0 - smoothstep(0.82, 0.9, mask.b) * step(0.5, dirt_amount));
		colour = mix(colour, mud.rgb * (0.85 + 0.25 * d1), bank * 0.85);
		roughness = mix(roughness, 0.55, bank);
		// Old railway bed (terrain_extra alpha): gravel ballast with weeds.
		float ballast = clamp((1.0 - extra.a) * 2.0, 0.0, 1.0);
		if (ballast > 0.004) {
			vec3 bed = vec3(0.5, 0.49, 0.47) * (0.74 + 0.16 * n1) * (0.9 + 0.2 * clods);
			bed = mix(bed, dirt_dark.rgb * 0.9, smoothstep(0.55, 0.8, n2) * 0.35);
			// Rotten sleepers every 0.65 m, about half of them still there.
			float slot = p.x / 0.65;
			float index = floor(slot);
			float present = step(fract(sin(index * 12.9898) * 43758.5453), 0.5);
			float across = abs(p.y - rail_z - (fract(index * 0.37) - 0.5) * 0.3);
			float sleeper = smoothstep(0.11 + pixel, 0.11 - pixel, abs(fract(slot) - 0.5) * 0.65)
				* smoothstep(1.2 + pixel, 1.2 - pixel, across) * present;
			bed = mix(bed, vec3(0.27, 0.21, 0.16) * (0.75 + 0.4 * d1), sleeper * 0.9);
			bump += sleeper * 0.8;
			if (pebbles_enabled) {
				vec4 big = pebbles(p, 0.28, 0.62, toward, pixel);
				vec4 small = pebbles(p + vec2(0.21, 0.07), 0.16, 0.66, toward, pixel);
				vec3 base = bed;
				bed = lay_stone(bed, gravel.rgb * (0.72 + 0.4 * small.z), small, 0.7);
				bed = lay_stone(bed, mix(base, gravel.rgb, 0.75) * (0.8 + 0.42 * big.z), big, 0.9);
				bump += (big.x * 0.4 + small.x * 0.25) * ballast;
			}
			float weeds = smoothstep(0.6, 0.78, n2 * 0.55 + d1 * 0.45) * 0.8;
			bed = mix(bed, meadow_colour(p, n1, n2, d1, d2, vec4(0.0), vec4(0.0)) * (0.75 + 0.2 * clods), weeds);
			colour = mix(colour, bed, ballast);
			roughness = mix(roughness, 0.9, ballast);
		}
	} else if (surface == 0) {
		// Packed earth, gently varying over a few metres.
		colour = mix(earth_dark.rgb, earth_light.rgb, smoothstep(0.25, 0.8, n1 * 0.55 + n2 * 0.45));
		colour *= 0.86 + 0.18 * clods + 0.1 * d1;
		// Dry dust in patches of a few metres, a little lighter and yellower.
		float dry = smoothstep(0.5, 0.72, texture(noise_large, p * 0.06 + vec2(0.13, 0.52)).r * 0.7 + d1 * 0.3);
		colour = mix(colour, dust.rgb * (0.92 + 0.12 * clods), dry * 0.32);
		// Trodden, darker earth.
		float pressed = smoothstep(0.58, 0.8, texture(noise_large, p * 0.045 + vec2(0.7, 0.1)).r);
		colour = mix(colour, colour * 0.86, pressed * (0.5 + 0.5 * (1.0 - dry)));
		trodden = pressed;
		// Rust run off from old scrap.
		float rusty = smoothstep(0.74, 0.86, texture(noise_large, p * 0.11 + vec2(0.82, 0.37)).r)
			* smoothstep(0.35, 0.65, clods);
		colour = mix(colour, rust.rgb * (0.85 + 0.3 * d1), rusty * 0.38);
		float oil = smoothstep(0.8, 0.84, texture(noise_large, p * 0.085 + vec2(0.4, 0.2)).r)
			* smoothstep(0.5, 0.7, d1);
		colour = mix(colour, vec3(0.1, 0.09, 0.085), oil * 0.7);
		roughness = mix(roughness, 0.3, oil);
		// Ground stays damp around the puddles.
		float damp = smoothstep(0.5, 0.78, mask.b + (clods - 0.5) * 0.2);
		colour = mix(colour, colour * 0.68, damp * 0.8);
		roughness = mix(roughness, 0.6, damp);
		if (pebbles_enabled) {
			// A few stones, more of them in stony patches, and finer grit.
			float stony = smoothstep(0.35, 0.75, n2 * 0.6 + clods * 0.4);
			vec4 stone = pebbles(p, 0.8, 0.08 + 0.22 * stony, toward, pixel);
			vec4 grit = pebbles(p + vec2(0.37, 0.19), 0.3, 0.15 + 0.3 * stony, toward, pixel);
			vec3 base = colour;
			colour = lay_stone(colour, mix(base, dust.rgb, 0.5 + 0.3 * grit.z), grit, 0.75);
			colour = lay_stone(colour, mix(base, gravel.rgb, 0.65) * (0.78 + 0.45 * stone.z), stone, 1.0);
			bump += stone.x * 0.5 + grit.x * 0.3;
		}
		// Grass creeping in where nobody walks: along the fence.
		vec2 inner = min(p - yard_rect.xy, yard_rect.xy + yard_rect.zw - p);
		float edge = min(inner.x, inner.y);
		float creep = smoothstep(1.7, 0.15, edge + (d1 - 0.5) * 1.3) * (0.55 + 0.45 * n2);
		// ... and in a few small tufts in quiet corners.
		float tufts = smoothstep(0.8, 0.86, texture(noise_large, p * 0.16 + vec2(0.61, 0.08)).r * 0.75 + clods * 0.25)
			* (1.0 - pressed) * (1.0 - damp);
		vec3 grass = meadow_colour(p, n1, n2, d1, d2, vec4(0.0), vec4(0.0)) * (0.7 + 0.2 * clods);
		colour = mix(colour, grass, max(creep * 0.85, tufts * 0.6));
	} else if (surface == 2) {
		colour = gravel.rgb * (0.86 + 0.2 * n1) * (0.9 + 0.2 * d1);
		float fine = smoothstep(0.45, 0.62, texture(noise_detail, p * 3.4 + vec2(0.2, 0.7)).r);
		colour = mix(colour * 0.72, colour * 1.12, fine);
		colour = mix(colour, dirt_dark.rgb, smoothstep(0.62, 0.8, n2) * 0.35);
		bump += fine * 0.9;
		if (pebbles_enabled) {
			// Loose chippings: stones in slightly different greys.
			vec4 big = pebbles(p, 0.34, 0.55, toward, pixel);
			vec4 small = pebbles(p + vec2(0.11, 0.43), 0.2, 0.6, toward, pixel);
			vec3 base = colour;
			colour = lay_stone(colour, gravel.rgb * (0.8 + 0.4 * small.z), small, 0.7);
			colour = lay_stone(colour, mix(base, gravel.rgb, 0.7) * (0.82 + 0.4 * big.z), big, 0.9);
			bump += big.x * 0.4 + small.x * 0.25;
		}
	} else {
		colour = concrete.rgb * (0.9 + 0.14 * n1) * (0.95 + 0.08 * grain);
		float crack = smoothstep(0.035, 0.0, abs(texture(noise_large, p * 0.12 + vec2(0.5, 0.5)).r - 0.5))
			* smoothstep(0.4, 0.7, d1);
		colour = mix(colour, colour * 0.55, crack * 0.7);
		colour = mix(colour, colour * 0.82, smoothstep(0.55, 0.8, n2) * 0.35);
		bump = grain * 0.08 - crack * 0.2;
		roughness = 0.88;
	}

	// Fallen leaves in drifts, two layers; fewer on the paths.
	if (leaves > 0.0) {
		float drift = smoothstep(0.35, 0.7, n2 * 0.55 + d1 * 0.45);
		float density = leaves * (mix(0.12, 1.0, drift) * (surface >= 2 ? 0.55 : 1.0) + extra.b * 0.4);
		vec4 under = fallen_leaves(p + vec2(0.07, 0.11), 0.21, density * 0.8, pixel);
		vec4 leaf = fallen_leaves(p, 0.16, density, pixel);
		colour = mix(colour, under.yzw * 0.78, under.x);
		colour = mix(colour, leaf.yzw, leaf.x);
		float covered = max(leaf.x, under.x);
		roughness = mix(roughness, 0.8, covered);
		bump += covered * 0.25;
	}

	// Wet ground after rain: darker and glossier everywhere; puddles in the
	// hollows (mask) and, once soaked, in the dents of the yard and the roads.
	float wet = smoothstep(0.35, 1.0, wetness);
	float soil = surface == 1 ? smoothstep(0.4, 0.6, mask.r) : (surface == 3 ? 0.4 : 1.0);
	colour *= 1.0 - 0.32 * wet * mix(0.5, 1.0, soil);
	// A soft sheen only: glossy stones would mirror the sky as bright chips.
	roughness = mix(roughness, 0.62, wet * 0.7);
	bump *= 1.0 - 0.45 * wet;
	float level = mix(0.9, 0.74, wetness);
	float puddle = smoothstep(level - 0.03, level + 0.07, mask.b + (d2 - 0.5) * 0.16 + (grain - 0.5) * 0.06);
	// Dents of one to three metres (about 8 % of the ground when soaked).
	float dent = (1.0 - n1) * 0.6 + (1.0 - n2) * 0.3 + (d1 - 0.5) * 0.08;
	float threshold = mix(0.9, 0.57, wet);
	puddle = max(puddle, smoothstep(threshold, threshold + 0.025, dent));
	puddle *= soil;
	colour = mix(colour, colour * 0.3, puddle * 0.9);
	roughness = mix(roughness, 0.03, puddle);
	bump *= 1.0 - puddle;
	float rings = 0.0;
	if (raining > 0.0 && puddle > 0.01) {
		rings = rain_rings(p, pixel, TIME) * puddle * raining;
		bump += rings * 0.8;
	}
	if (snow > 0.0) {
		float lying = snow * (surface == 2 ? 0.6 : (surface == 3 ? 0.75 : 1.0)) * (1.0 - trodden * 0.4);
		float cover = smoothstep(0.3, 0.6, lying + (d1 - 0.5) * 0.5) * (1.0 - puddle);
		// Snow is a soft blue-white with drifts, not paper white.
		vec3 snow_colour = mix(vec3(0.66, 0.71, 0.8), vec3(0.82, 0.85, 0.9), smoothstep(0.3, 0.7, n2 * 0.5 + d1 * 0.5));
		snow_colour *= 0.96 + 0.06 * d2;
		// Thin snow shows the ground through: grey slush at the edges.
		float thin = smoothstep(0.75, 0.35, lying + (d1 - 0.5) * 0.5);
		snow_colour = mix(snow_colour, mix(colour, snow_colour, 0.55), thin * 0.6);
		colour = mix(colour, snow_colour, cover);
		roughness = mix(roughness, 0.7, cover);
	}

	ALBEDO = colour * brightness;
	// Puddles mirror the sky (stylised: real water seen from this high reflects little).
	EMISSION = sky_tint * (puddle * reflection * (0.75 + 0.5 * d2) + rings * 0.3);
	ROUGHNESS = roughness;
	SPECULAR = mix(0.25, 0.6, puddle);
	// Bump from the procedural height (screen-space derivatives).
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float hx = dFdx(bump);
	float hy = dFdy(bump);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 gradient = sign(det) * (hx * r1 + hy * r2);
	NORMAL = normalize(abs(det) * NORMAL - gradient * bump_strength * 0.06);
}
