shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec2 half_size;
uniform float soft_edge;
uniform float ring_width;
uniform float socket_alpha;
uniform float ring_alpha;
uniform vec4 ink_color : source_color;
uniform vec4 ring_color : source_color;

varying vec2 socket_point;

void vertex() {
	socket_point = VERTEX;
}

void fragment() {
	vec2 edge_normal = normalize(half_size.yx);
	float from_edge = dot(edge_normal, half_size * vec2(1.0, 0.0) - abs(socket_point));
	float fill = smoothstep(-soft_edge, soft_edge, from_edge) * socket_alpha;
	float aa = 0.5 * fwidth(from_edge);
	float ring = (smoothstep(-aa, aa, from_edge) - smoothstep(ring_width - aa, ring_width + aa, from_edge)) * ring_alpha;
	COLOR = vec4(ring_color.rgb * ring + ink_color.rgb * fill * (1.0 - ring), ring + fill * (1.0 - ring));
}
