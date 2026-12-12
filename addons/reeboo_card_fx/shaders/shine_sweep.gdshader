// REEBOO Card FX Kit - Shine Sweep: a soft diagonal light bar sweeps over the card every few seconds (a glint on a glossy card),
// followed by a thinner second bar. The tilt pushes the bar, so moving the mouse also slides the shine.
shader_type canvas_item;
#include "res://addons/reeboo_card_fx/shaders/card_core.gdshaderinc"

group_uniforms effect;
uniform float strength : hint_range(0.0, 2.0, 0.01) = 0.8;
uniform vec4 shine_color : source_color = vec4(1.0, 0.98, 0.92, 1.0);
uniform float width : hint_range(0.02, 0.5, 0.01) = 0.12;
uniform float angle_deg : hint_range(0.0, 180.0, 1.0) = 60.0;
uniform float interval : hint_range(0.3, 10.0, 0.05) = 2.6;
uniform float sweep_time : hint_range(0.1, 3.0, 0.05) = 0.9;
uniform float tilt_response : hint_range(0.0, 3.0, 0.05) = 1.0;
uniform float bright_parts_only : hint_range(0.0, 1.0, 0.01) = 0.3;
// -1 = sweep on its own every `interval` seconds; 0..1 = hold the shine at this point of the sweep (drive it from code, e.g. on hover)
uniform float sweep_position : hint_range(-1.0, 1.0, 0.01) = -1.0;
group_uniforms;

void vertex() {
	card_vertex(VERTEX, UV, TEXTURE_PIXEL_SIZE);
}

void fragment() {
	CardHit h = card_hit(UV, TEXTURE_PIXEL_SIZE);
	vec4 base = card_sample(TEXTURE, h);
	vec3 col = base.rgb;
	float a = radians(angle_deg);
	float along = dot(h.p, vec2(cos(a), sin(a)));
	float span = h.half_size.x + 0.6;
	float ph = sweep_position >= 0.0 ? sweep_position : mod(card_time(TIME), interval) / sweep_time;    // > 1 while waiting
	float pos = mix(-span - width * 3.0, span + width * 3.0, clamp(ph, 0.0, 1.0))
		+ (h.view.x + h.view.y * 0.5) * 0.35 * tilt_response;
	float bar = exp(-pow((along - pos) / width, 2.0));
	float bar2 = exp(-pow((along - pos + width * 2.6) / (width * 0.35), 2.0)) * 0.55;
	float active = step(ph, 1.0);
	float lum = card_luma(col);
	float w = mix(1.0, 0.35 + lum, bright_parts_only);
	col += shine_color.rgb * (bar + bar2) * strength * w * active;
	COLOR = card_finish(col, base.a, h, vec4(0.0));
}
