shader_type canvas_item;
render_mode unshaded;

uniform vec4 rim_color : source_color;
uniform float over_alpha = 0.0;
uniform float fill_alpha = 0.0;
uniform int fill_count = 0;
uniform float fill_opaque_threshold;
uniform vec4 fill_grid; // Board origin and game-pixel size in board coordinates.
uniform sampler2D fill_atlas : filter_linear, repeat_disable;
uniform sampler2D fill_objects : filter_nearest, repeat_disable;
uniform vec4 fill_objects_values[48];
uniform sampler2D body_atlas : filter_linear, repeat_disable;
uniform sampler2D body_rows : filter_nearest, repeat_disable;
uniform vec4 body_rows_values[48];
uniform int body_count = 0;
uniform sampler2D silhouette_texture : repeat_disable;
uniform bool body_rim = false;
uniform sampler2D body_holes : filter_nearest, repeat_disable;
uniform vec2 radius_uv;
uniform vec2 radius_source;
uniform vec2 mask_min;
uniform vec2 mask_max;
uniform vec4 object_rect;
varying float fade_alpha;
const int OUTER_SAMPLES = 16;
const int INNER_SAMPLES = 8;

void vertex() {
	// Expand the quad too: opaque pixels touching a source edge still have a
	// complete outside rim. radius_uv is 2 * zoom in board destination pixels.
	fade_alpha = COLOR.a;
	VERTEX += sign(VERTEX) * radius_source;
	UV = mix(mask_min - radius_uv, mask_max + radius_uv, (UV - mask_min) / (mask_max - mask_min));
}

float mask_at(vec2 uv) {
	if (any(lessThan(uv, mask_min)) || any(greaterThan(uv, mask_max))) return 0.0;
	return texture(silhouette_texture, uv).a;
}

bool body_hole(vec2 uv) {
	vec2 size = vec2(textureSize(silhouette_texture, 0));
	ivec2 lower = ivec2(round(mask_min * size));
	ivec2 upper = ivec2(round(mask_max * size));
	ivec2 pixel = ivec2(floor(uv * size));
	if (any(lessThan(pixel, lower)) || any(greaterThanEqual(pixel, upper))) return false;
	if (any(notEqual(textureSize(body_holes, 0), upper - lower))) return false;
	return texelFetch(body_holes, pixel - lower, 0).r > 0.5;
}

vec4 fill_value(int column, int row) {
	if (fill_count <= 16) return fill_objects_values[row * 3 + column];
	return texelFetch(fill_objects, ivec2(column, row), 0);
}

// Each row holds the object's board rect, atlas rect (texels) and reveal alpha.
float object_cover(vec2 point) {
	float cover = 0.0;
	vec2 atlas_size = vec2(textureSize(fill_atlas, 0));
	for (int row = 0; row < fill_count; row++) {
		vec4 rect = fill_value(0, row);
		vec2 local = (point - rect.xy) / rect.zw;
		if (any(lessThan(local, vec2(0.0))) || any(greaterThanEqual(local, vec2(1.0)))) continue;
		vec4 region = fill_value(1, row);
		float opaque = textureLod(fill_atlas, (region.xy + local * region.zw) / atlas_size, 0.0).a;
		if (opaque <= fill_opaque_threshold) continue;
		cover = max(cover, fill_value(2, row).r);
		if (cover >= 1.0) break;
	}
	return cover;
}

vec4 body_value(int column, int row) {
	if (body_count <= 16) return body_rows_values[row * 3 + column];
	return texelFetch(body_rows, ivec2(column, row), 0);
}

float body_cover(vec2 point, float cover) {
	vec2 atlas_size = vec2(textureSize(body_atlas, 0));
	for (int row = 0; row < body_count; row++) {
		vec4 rect = body_value(0, row);
		vec2 local = (point - rect.xy) / rect.zw;
		if (any(lessThan(local, vec2(0.0))) || any(greaterThanEqual(local, vec2(1.0)))) continue;
		vec4 region = body_value(1, row);
		float opaque = textureLod(body_atlas, (region.xy + local * region.zw) / atlas_size, 0.0).a;
		if (opaque <= fill_opaque_threshold) continue;
		cover = max(cover, body_value(2, row).r);
		if (cover >= 1.0) break;
	}
	return cover;
}

void fragment() {
	float center = mask_at(UV);
	float outside = center;
	if (center < 1.0) {
		for (int i = 0; i < OUTER_SAMPLES; i++) {
			float angle = float(i) * 6.28318530718 / float(OUTER_SAMPLES);
			outside = max(outside, mask_at(UV + vec2(cos(angle), sin(angle)) * radius_uv));
		}
		// The inner ring closes gaps beside single-pixel weapons and rig parts.
		for (int i = 0; i < INNER_SAMPLES; i++) {
			float angle = float(i) * 6.28318530718 / float(INNER_SAMPLES);
			outside = max(outside, mask_at(UV + vec2(cos(angle), sin(angle)) * radius_uv * 0.5));
		}
	}
	float mask = max(0.0, outside - center);
	if (body_rim && mask > 0.0 && body_hole(UV)) mask = 0.0;
	float base_alpha = rim_color.a * fade_alpha;
	float residual = max(0.0, (base_alpha - over_alpha) * mask) / max(0.00001, 1.0 - over_alpha * mask);
	// UV spans object_rect linearly, so this is the pixel's board position.
	vec2 point = object_rect.xy + (UV - mask_min) / (mask_max - mask_min) * object_rect.zw;
	float fill = 0.0;
	if ((fill_count > 0 || body_count > 0) && fill_alpha > 0.0 && fade_alpha > 0.0 && center > 0.0) {
		vec2 cell = floor((point - fill_grid.xy) / fill_grid.zw);
		if (mod(cell.x + cell.y, 2.0) == 0.0) {
			float cover = fill_count > 0 ? object_cover(point) : 0.0;
			if (body_count > 0 && cover < 1.0) cover = body_cover(point, cover);
			fill = center * cover * fill_alpha * fade_alpha;
		}
	}
	// Both layers use the same team RGB. Composite the rim over its fill.
	COLOR = vec4(rim_color.rgb, residual + fill * (1.0 - residual));
}
