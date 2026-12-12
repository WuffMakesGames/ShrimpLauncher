// REEBOO Card FX Kit - Holographic: rainbow interference bands and a fine diffraction grid that slide across the card as it tilts.
// The bands are strongest on mid and bright parts of the art (like holo foil under printed ink).
shader_type canvas_item;
#include "res://addons/reeboo_card_fx/shaders/card_core.gdshaderinc"

group_uniforms effect;
uniform float strength : hint_range(0.0, 1.0, 0.01) = 0.85;
uniform float band_scale : hint_range(0.2, 8.0, 0.05) = 1.6;
uniform float band_angle_deg : hint_range(0.0, 180.0, 1.0) = 35.0;
uniform float tilt_response : hint_range(0.0, 3.0, 0.05) = 1.0;
uniform float grid_scale : hint_range(10.0, 200.0, 1.0) = 70.0;
uniform float grid_strength : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float saturation : hint_range(0.0, 1.0, 0.01) = 0.85;
uniform float luma_low : hint_range(0.0, 1.0, 0.01) = 0.12;
uniform float luma_high : hint_range(0.0, 1.0, 0.01) = 0.7;
uniform float speed : hint_range(0.0, 2.0, 0.01) = 0.12;
uniform vec4 holo_tint : source_color = vec4(1.0);
group_uniforms;

void vertex() {
	card_vertex(VERTEX, UV, TEXTURE_PIXEL_SIZE);
}

void fragment() {
	CardHit h = card_hit(UV, TEXTURE_PIXEL_SIZE);
	vec4 base = card_sample(TEXTURE, h);
	vec3 col = base.rgb;
	if (h.front > 0.5) {
		float a = radians(band_angle_deg);
		vec2 dir = vec2(cos(a), sin(a));
		float t = card_time(TIME) * speed;
		float along = dot(h.p, dir) * band_scale;
		float shift = (h.view.x * 0.55 + h.view.y * 0.35) * tilt_response;
		// second, slower band set at another angle makes interference "moire" like real holo film
		float along2 = dot(h.p, vec2(-dir.y, dir.x)) * band_scale * 0.45;
		float idx = along + shift + t + 0.18 * sin(along2 * 6.0 + shift * 2.0);
		vec3 rb = mix(vec3(card_luma(card_rainbow(idx))), card_rainbow(idx), saturation) * holo_tint.rgb;
		// fine diffraction grid (two crossed line sets), brightens where the lines meet
		vec2 g = h.p * grid_scale;
		float grid = 0.5 + 0.5 * sin(g.x + g.y * 0.35 + shift * 9.0) * sin(g.y - g.x * 0.35 - shift * 7.0);
		grid = mix(1.0, 0.55 + 0.9 * grid, grid_strength);
		float lum = card_luma(col);
		float w = smoothstep(luma_low, luma_high, lum) * strength;
		// light falloff: the holo flashes brighter where the band crosses the glare direction
		float flash = 0.65 + 0.35 * sin(idx * 6.28318 * 0.5 + 1.0);
		vec3 holo = col * (0.55 + 0.45 * rb * 1.6) + rb * 0.38 * grid * flash;
		col = mix(col, holo, w);
	}
	COLOR = card_finish(col, base.a, h, vec4(0.0));
}
