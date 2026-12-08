// Tegola ink shader ("Ink & lantern"): flat colour with a watercolour wash, one soft
// light band, ink hatching in shadow, loose tile rows on roofs, per-house colour variation.
shader_type spatial;
render_mode specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 ink : source_color = vec4(0.1, 0.08, 0.12, 1.0);
uniform vec3 sun_dir = vec3(-0.5, 0.75, 0.3);
uniform float hatch = 0.5;
uniform float hatch_spacing = 7.0;
uniform float wash = 0.15;
uniform bool vary = false;
uniform vec4 alt1 : source_color = vec4(1.0);
uniform vec4 alt2 : source_color = vec4(1.0);
uniform float tile_lines = 0.0;
uniform bool use_top = false;
uniform vec4 top_tint : source_color = vec4(1.0);
uniform vec3 flash = vec3(0.0);

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = tint.rgb;
	if (use_top && wn.y > 0.7) {
		c = top_tint.rgb;
	} else if (vary) {
		float k = hash(floor(wp.xz / 8.6 + 0.5));
		c = k < 0.33 ? c : (k < 0.66 ? alt1.rgb : alt2.rgb);
	}
	float w = noise(wp.xz * 0.45 + wp.y * 0.3) * 0.6 + noise(wp.xz * 1.7 - wp.y) * 0.4;
	c *= 1.0 + (w - 0.5) * wash;
	// Roof tiles drawn as loose ink rows on upward faces.
	if (tile_lines > 0.0 && wn.y > 0.7) {
		float row = fract(wp.z * 1.6 + noise(wp.xz * 2.0) * 0.25);
		float col = fract(wp.x * 2.2 + floor(wp.z * 1.6) * 0.5);
		float l = step(row, 0.07) + step(col, 0.05) * step(0.2, row);
		c = mix(c, ink.rgb, clamp(l, 0.0, 1.0) * tile_lines);
	}
	float nl = dot(normalize(wn), normalize(sun_dir));
	float lines = step(0.55, fract((FRAGCOORD.x - FRAGCOORD.y) / hatch_spacing));
	float shade = 1.0 - smoothstep(0.05, 0.25, nl);
	c = mix(c, ink.rgb, shade * hatch * lines * 0.55);
	ALBEDO = c;
	EMISSION = flash;
}

void light() {
	float d = dot(NORMAL, LIGHT) * ATTENUATION;
	float band = smoothstep(0.06, 0.14, d);
	DIFFUSE_LIGHT += LIGHT_COLOR * band * 0.55;
}
