shader_type canvas_item;
render_mode unshaded; // visível mesmo com as luzes apagadas

uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 1.0); // Cor (padrão: branco)
uniform float line_thickness : hint_range(0, 10) = 1.0; // Espessura

void fragment() {
	vec2 size = TEXTURE_PIXEL_SIZE * line_thickness;
	float outline = 0.0;

	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			if (i == 0 && j == 0) continue;
			outline += texture(TEXTURE, UV + vec2(float(i), float(j)) * size).a;
		}
	}
	outline = min(outline, 1.0);

	vec4 color = texture(TEXTURE, UV);
	COLOR = mix(color, line_color, clamp(outline - color.a, 0.0, 1.0));
}
