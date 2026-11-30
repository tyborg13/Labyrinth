shader_type canvas_item;
render_mode unshaded;

uniform sampler2D bodies : filter_nearest, repeat_disable;
uniform sampler2D live_bodies : filter_nearest, repeat_disable;
uniform sampler2D body_rows : filter_nearest, repeat_disable;
uniform sampler2D body_strengths : filter_nearest, repeat_disable;
// Small tables are submitted as uniforms to avoid uploading textures during clips.
uniform vec4 body_row_values[48];
uniform vec2 body_strength_values[16];
uniform int body_count = 0;
uniform float strength_clock;
uniform vec4 grid;
varying vec2 content_point;

void vertex() {
	content_point = VERTEX;
}

vec4 body_value(int column, int row) {
	if (body_count <= 16) return body_row_values[row * 3 + column];
	return texelFetch(body_rows, ivec2(column, row), 0);
}

void fragment() {
	// Same board-local checker as the prop show-through.
	vec2 cell = floor((content_point - grid.xy) / grid.zw);
	if (mod(cell.x + cell.y, 2.0) != 0.0) discard;
	float strength = 0.0;
	for (int row = 0; row < body_count; row++) {
		vec4 body = body_value(0, row);
		vec2 uv = (content_point - body.xy) / body.zw;
		if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) continue;
		vec4 region = body_value(1, row);
		vec2 flags = body_value(2, row).rg;
		if (flags.x == 0.0 && flags.y != 0.0) uv.x = 1.0 - uv.x;
		ivec2 texel = ivec2(region.xy + min(floor(uv * region.zw), region.zw - 1.0));
		if (flags.x != 0.0) {
			if (texelFetch(live_bodies, texel, 0).a > 0.0) break;
			continue;
		}
		if (texelFetch(bodies, texel, 0).r == 0.0) continue;
		vec2 ramp = body_count <= 16 ? body_strength_values[row]
			: texelFetch(body_strengths, ivec2(0, row), 0).rg;
		strength = ramp.y != 0.0 ? clamp(strength_clock - ramp.x, 0.0, 1.0) : ramp.x;
		break;
	}
	if (strength <= 0.0) discard;
	COLOR.a *= strength;
}
