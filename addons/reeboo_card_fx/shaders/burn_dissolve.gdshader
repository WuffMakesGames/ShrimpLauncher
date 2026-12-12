// REEBOO Card FX Kit - Burn Dissolve: the card burns away (destroy / discard). A glowing ember edge eats through the card along
// a noise front, with a charred band behind it and sparks of heat. Animate `progress` 0 -> 1 (card_fx demo: 0.9 s).
shader_type canvas_item;
#include "res://addons/reeboo_card_fx/shaders/card_core.gdshaderinc"

group_uniforms effect;
uniform float progress : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform vec4 ember_hot : source_color = vec4(1.0, 0.92, 0.55, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, 0.42, 0.08, 1.0);
uniform vec4 char_color : source_color = vec4(0.12, 0.05, 0.03, 1.0);
uniform float edge_width : hint_range(0.0, 0.3, 0.005) = 0.06;
uniform float char_width : hint_range(0.0, 0.3, 0.005) = 0.08;
uniform float noise_scale : hint_range(0.5, 20.0, 0.1) = 4.0;
// 0 = burns in random patches, 1 = burns from the bottom up, -1 = from the top down
uniform float direction : hint_range(-1.0, 1.0, 0.01) = 0.78;
uniform float glow : hint_range(0.0, 3.0, 0.01) = 1.6;
uniform float flicker_speed : hint_range(0.0, 4.0, 0.01) = 1.0;
group_uniforms;

float burn_field(vec2 p) {
	float n = clamp((card_fbm(p * noise_scale + 3.1) - 0.2) / 0.6, 0.0, 1.0);
	float ramp = clamp(0.5 - p.y * sign(direction), 0.0, 1.0);    // 0 at the side that burns first
	return mix(n, n * 0.4 + ramp * 0.6, abs(direction));
}

void vertex() {
	card_vertex(VERTEX, UV, TEXTURE_PIXEL_SIZE);
}

void fragment() {
	CardHit h = card_hit(UV, TEXTURE_PIXEL_SIZE);
	vec4 base = card_sample(TEXTURE, h);
	vec3 col = base.rgb;
	float t = card_time(TIME) * flicker_speed;
	float n = burn_field(h.p);
	float thr = mix(-edge_width - char_width, 1.0, progress);
	float alive = smoothstep(thr - 0.004, thr + 0.004, n);
	float e = clamp((n - thr) / max(edge_width, 0.001), 0.0, 1.0);          // 0 at the cut, 1 past the ember band
	float c = clamp((n - thr - edge_width) / max(char_width, 0.001), 0.0, 1.0);
	float fl = 0.85 + 0.15 * card_noise(h.p * 30.0 + t * 6.0);
	vec3 ember = mix(ember_hot.rgb, ember_color.rgb, smoothstep(0.0, 0.8, e)) * glow * fl;
	col = mix(col, char_color.rgb, (1.0 - c) * (1.0 - c) * step(0.001, progress) * 0.8);
	col = mix(ember, col, smoothstep(0.55, 1.0, e));
	float a = base.a * alive;
	// heat haze just outside the cut: a faint orange glow on the burnt side
	float halo = (1.0 - alive) * exp(-max(thr - n, 0.0) / 0.03) * step(0.001, progress) * h.inside;
	vec4 outer = vec4(ember_color.rgb * halo * 0.6, halo * 0.6);
	float shadow_left = step(0.001, progress) > 0.5 ? smoothstep(thr, thr + 0.15, burn_field(card_shadow_point(h))) * (1.0 - progress) : 1.0;
	COLOR = card_finish_ex(col, a, h, outer, shadow_left);
}
