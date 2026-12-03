shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

// Use the CanvasGroup's premultiplied backing pixels.
void fragment() {
	vec4 panel = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (panel.a > 0.0001) {
		panel.rgb /= panel.a;
	}
	float luma = dot(panel.rgb, vec3(0.2126, 0.7152, 0.0722));
	panel.rgb = mix(vec3(luma), panel.rgb, 0.45) * 0.70;
	COLOR *= panel;
}
