// Ink outline: inverted hull pushed out along normals, with a wobbly, hand-drawn
// line weight. Drawn on a slightly larger copy of each mesh, back faces only.
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 color : source_color = vec4(0.1, 0.08, 0.12, 1.0);
uniform float width = 0.03;
uniform float wobble = 0.7;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = fract(sin(dot(floor(w * 2.5), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	VERTEX += NORMAL * width * (1.0 - wobble * 0.5 + wobble * n);
}

void fragment() {
	ALBEDO = color.rgb;
}
