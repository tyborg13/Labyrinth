shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec4 contour[36];
uniform int edge_count;
uniform bool inside_zone;
uniform bool keyline;
uniform vec2 hatch_normal;
uniform float hatch_phase;
uniform float pixel_scale;
uniform float fill_alpha;
uniform float darken;
uniform float hatch_period;
uniform float hatch_duty;
uniform float hatch_alpha_offset;
uniform float inner_depth;
uniform float inner_alpha;
uniform float rim_width;
uniform float rim_alpha;
uniform float keyline_width;
uniform float keyline_alpha;
uniform vec3 glow_widths;
uniform vec3 glow_alphas;
uniform vec4 ink_color : source_color;
uniform vec4 fill_color : source_color;
uniform vec4 rim_color : source_color;
uniform vec4 glow_color : source_color;

varying vec2 floor_px;
varying float group_alpha;

void vertex() {
	floor_px = VERTEX / pixel_scale;
	group_alpha = COLOR.a;
}

vec4 over(vec4 base, vec3 rgb, float alpha) {
	return vec4(rgb * alpha, alpha) + base * (1.0 - alpha);
}

vec3 below_distance(vec3 limit, float distance, float aa) {
	return 1.0 - smoothstep(limit - aa, limit + aa, vec3(distance));
}

void fragment() {
	float aa = 0.5 * fwidth(floor_px.y);
	float distance_sq = 1e12;
	for (int i = 0; i < edge_count; i++) {
		vec2 edge = contour[i].zw - contour[i].xy;
		vec2 to_point = floor_px - contour[i].xy;
		vec2 delta = to_point - edge * clamp(dot(to_point, edge) / dot(edge, edge), 0.0, 1.0);
		distance_sq = min(distance_sq, dot(delta, delta));
	}
	float distance = sqrt(distance_sq);
	vec4 paint = vec4(0.0);
	if (inside_zone) {
		// Compose the passes against transparent black. Premultiplied blending
		// applies the remaining multiplier to the actual floor underneath.
		paint.a = darken * group_alpha;
		paint = over(paint, fill_color.rgb, fill_alpha * group_alpha);
		float across = dot(floor_px, hatch_normal) + hatch_phase;
		float stripe = abs(fract(across / hatch_period) - 0.5) * hatch_period;
		float stripe_half_width = hatch_period * hatch_duty * 0.5;
		float hatch = 1.0 - smoothstep(stripe_half_width - aa, stripe_half_width + aa, stripe);
		paint = over(paint, rim_color.rgb, hatch * (fill_alpha - hatch_alpha_offset) * group_alpha);
		vec3 bands = below_distance(vec3(rim_width, inner_depth, 0.0), distance, aa);
		paint = over(paint, ink_color.rgb, max(0.0, bands.y - bands.x) * inner_alpha * group_alpha);
		paint = over(paint, rim_color.rgb, bands.x * rim_alpha * group_alpha);
	} else {
		if (keyline) {
			float band = 1.0 - smoothstep(keyline_width - aa, keyline_width + aa, distance);
			paint = over(paint, ink_color.rgb, band * keyline_alpha * group_alpha);
		}
		// Add light after the keyline without increasing destination attenuation.
		paint.rgb += glow_color.rgb * dot(below_distance(glow_widths, distance, aa), glow_alphas) * group_alpha;
	}
	COLOR = paint;
}
