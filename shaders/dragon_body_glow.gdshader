shader_type canvas_item;

uniform sampler2D glow_mask : filter_nearest, repeat_disable;
uniform vec4 key_color : source_color;
uniform vec4 halo_color : source_color;
uniform float halo_strength;
uniform float level;

varying vec4 part_modulate;

void vertex() {
	part_modulate = COLOR;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	float mask = texture(glow_mask, UV).r;
	if (mask > 0.75) {
		paint.rgb = mix(paint.rgb, key_color.rgb, level);
	} else if (mask > 0.25) {
		paint.rgb = mix(paint.rgb, halo_color.rgb, halo_strength * level);
	}
	COLOR = paint * part_modulate;
}
