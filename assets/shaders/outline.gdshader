// Inverted-hull outline: drawn on a slightly larger copy of a mesh, back faces only.
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 color : source_color = vec4(0.07, 0.08, 0.16, 1.0);

void fragment() {
	ALBEDO = color.rgb;
}
