// REEBOO Card FX Kit - Foil: a cool metallic foil print. Ripples and diagonal bands of silver-blue light run over the card and
// slide with the tilt; colourful parts of the art keep their hue but turn metallic.
shader_type canvas_item;
#include "res://addons/reeboo_card_fx/shaders/card_core.gdshaderinc"

group_uniforms effect;
uniform float strength : hint_range(0.0, 1.0, 0.01) = 0.85;
uniform vec4 foil_color : source_color = vec4(0.62, 0.78, 1.0, 1.0);
uniform vec4 shine_color : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform float ripple_scale : hint_range(1.0, 40.0, 0.5) = 13.0;
uniform float band_scale : hint_range(1.0, 30.0, 0.5) = 7.0;
uniform float band_sharpness : hint_range(1.0, 16.0, 0.5) = 4.0;
uniform float tilt_response : hint_range(0.0, 3.0, 0.05) = 1.0;
uniform float metal : hint_range(0.0, 1.0, 0.01) = 0.7;
uniform float speed : hint_range(0.0, 2.0, 0.01) = 0.25;
group_uniforms;

void vertex() {
	card_vertex(VERTEX, UV, TEXTURE_PIXEL_SIZE);
}

void fragment() {
	CardHit h = card_hit(UV, TEXTURE_PIXEL_SIZE);
	vec4 base = card_sample(TEXTURE, h);
	vec3 col = base.rgb;
	if (h.front > 0.5) {
		float t = card_time(TIME) * speed;
		vec2 tv = h.view * tilt_response;
		vec2 c = h.p - tv * 0.35;
		float ripple = sin(length(c) * ripple_scale - t * 4.0) * smoothstep(0.0, 0.35, length(c));
		float ang = atan(c.y, c.x);
		float swirl = sin(ang * 3.0 + t * 1.5 + tv.x * 2.0) * 0.3;
		float b1 = sin(dot(h.p, vec2(0.8, 0.6)) * band_scale + tv.x * 4.0 + tv.y * 2.0 + t);
		float b2 = sin(dot(h.p, vec2(-0.5, 0.86)) * band_scale * 0.7 - tv.y * 3.0 - t * 0.7);
		float f = clamp(0.5 + 0.22 * ripple + 0.18 * swirl + 0.2 * b1 * b2, 0.0, 1.0);
		float lum = card_luma(col);
		float chroma = max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b));
		// metallic body: the art's own colour pushed toward the foil colour and modulated by the foil field
		vec3 metal_col = mix(col, (vec3(lum) * 0.8 + 0.1) * foil_color.rgb * 1.2, metal) * (0.6 + 0.65 * f);
		metal_col.b += chroma * 0.18 * f;
		float shine = pow(f, band_sharpness) * 1.7;
		vec3 foil = metal_col + shine_color.rgb * shine * (0.35 + 0.65 * lum);
		col = mix(col, foil, strength);
	}
	COLOR = card_finish(col, base.a, h, vec4(0.0));
}
