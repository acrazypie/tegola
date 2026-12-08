// Tegola toon shader: three hard light bands, world-space pixel textures, hit flash.
// Textures are projected from the dominant world axis (no blending), so every
// box, cylinder and slab gets crisp, correctly-scaled pixels without UV work.
shader_type spatial;
render_mode specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform sampler2D tex_top : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform bool use_tex = false;
uniform bool use_top = false;
uniform float tex_scale = 0.41666;
uniform vec3 flash = vec3(0.0);

varying vec3 world_pos;
varying vec3 world_nrm;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = tint.rgb;
	vec3 n = abs(world_nrm);
	vec2 uv;
	bool up_face = n.y >= n.x && n.y >= n.z;
	if (up_face) {
		uv = world_pos.xz;
	} else if (n.x >= n.z) {
		uv = vec2(world_pos.z, -world_pos.y);
	} else {
		uv = vec2(world_pos.x, -world_pos.y);
	}
	if (use_top && up_face && world_nrm.y > 0.0) {
		c *= texture(tex_top, uv * tex_scale).rgb;
	} else if (use_tex) {
		c *= texture(tex, uv * tex_scale).rgb;
	}
	ALBEDO = c;
	EMISSION = flash;
}

void light() {
	float d = dot(NORMAL, LIGHT) * ATTENUATION;
	float band = d > 0.45 ? 1.0 : (d > 0.08 ? 0.55 : 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * band / PI;
}
