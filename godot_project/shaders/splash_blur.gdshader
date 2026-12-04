shader_type canvas_item;

uniform float blur_radius : hint_range(0.0, 0.06) = 0.05;

void fragment() {
	vec2 ps = TEXTURE_PIXEL_SIZE;
	vec4 col = vec4(0.0);
	float total = 0.0;
	int taps = 2;
	for (int i = -taps; i <= taps; i++) {
		for (int j = -taps; j <= taps; j++) {
			col += texture(TEXTURE, UV + vec2(float(i), float(j)) * blur_radius * ps);
			total += 1.0;
		}
	}
	COLOR = col / total;
}
