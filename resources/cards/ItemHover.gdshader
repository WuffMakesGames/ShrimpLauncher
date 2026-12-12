shader_type canvas_item;

uniform float hover: hint_range(0.0, 1.0, 0.1) = 0.0;
uniform sampler2D gradient: filter_linear;

void fragment() {
	COLOR.rgb *= min(texture(gradient, UV).r + (1.0 * (1.0 - hover)), 1.0);
}
