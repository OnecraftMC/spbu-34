shader_type canvas_item;

// Post-process PS1 / CRT kotor:
// blur halus -> chromatic aberration -> tint TV lama -> grain -> dither -> 15-bit color.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

uniform float blur_amount : hint_range(0.0, 2.0) = 0.4;
uniform float aberration : hint_range(0.0, 3.0) = 0.35;
uniform float color_levels : hint_range(4.0, 64.0) = 32.0;
uniform float dither_strength : hint_range(0.0, 2.0) = 0.55;
uniform float grain_strength : hint_range(0.0, 0.3) = 0.01;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.28;
uniform float vignette_pow : hint_range(1.0, 5.0) = 2.5;
uniform float lens_distort : hint_range(0.0, 0.1) = 0.03;
uniform float lift : hint_range(0.0, 0.2) = 0.02;
uniform float saturation : hint_range(0.0, 1.5) = 0.92;
uniform float brightness : hint_range(0.0, 2.0) = 1.0;
uniform vec3 tint = vec3(0.96, 1.0, 0.96);
uniform vec2 internal_resolution = vec2(320.0, 240.0);

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 texel = 1.0 / vec2(textureSize(screen_texture, 0));

	// Lens distortion (barrel) - apply before sampling for correct edge stretch
	vec2 center = uv - 0.5;
	float r2 = dot(center, center);
	float distort = 1.0 + lens_distort * r2;
	uv = 0.5 + center * distort;

	// Soft focus: 5 tap kotak kecil, tetap memakai sampling nearest.
	vec3 col = texture(screen_texture, uv).rgb * 0.4;
	col += texture(screen_texture, uv + vec2(texel.x, 0.0) * blur_amount).rgb * 0.15;
	col += texture(screen_texture, uv - vec2(texel.x, 0.0) * blur_amount).rgb * 0.15;
	col += texture(screen_texture, uv + vec2(0.0, texel.y) * blur_amount).rgb * 0.15;
	col += texture(screen_texture, uv - vec2(0.0, texel.y) * blur_amount).rgb * 0.15;

	// Chromatic aberration horizontal.
	vec2 ca = vec2(aberration, 0.0) * texel;
	col.r = mix(col.r, texture(screen_texture, uv + ca).r, 0.75);
	col.b = mix(col.b, texture(screen_texture, uv - ca).b, 0.75);

	// Warna TV lama: sedikit pudar, kehijauan, hitam terangkat.
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);
	col = col * tint * brightness + lift;

	// Peripheral vignette - stronger falloff at edges, mimics human vision
	float dist = distance(uv, vec2(0.5));
	float vignette = 1.0 - smoothstep(0.35, 1.0, dist);
	float peripheral_dark = mix(1.0, 0.45, pow(vignette, vignette_pow));
	col *= peripheral_dark;

	// Grain animasi.
	vec2 px = floor(uv * internal_resolution);
	float noise = hash(px + floor(TIME * 14.0) * 17.0);
	col += (noise - 0.5) * grain_strength;

	// Ordered dithering + kuantisasi 5 bit per kanal (15-bit color).
	float dither = bayer4(px) - 0.5;
	col += dither * dither_strength / color_levels;
	col = clamp(col, 0.0, 1.0);
	col = floor(col * color_levels + 0.5) / color_levels;

	COLOR = vec4(col, 1.0);
}