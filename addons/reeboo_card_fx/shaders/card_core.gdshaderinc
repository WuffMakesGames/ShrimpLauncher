// REEBOO Card FX Kit - card core (shared by every card shader).
// Fake 3D card on a 2D CanvasItem (Sprite2D or TextureRect): perspective tilt, flip with a back face, light and glare,
// hover highlight and a soft drop shadow. The quad is grown by `margin` so the tilted card, its shadow and outer glows fit.
// The card is a plane seen by a pinhole camera; every pixel casts a ray through the plane and reads the card at the hit point.
// Copyright (c) 2026 REEBOO Labs. See LICENSE.txt.

group_uniforms card;
// x: left/right (+ pushes the right edge away), y: up/down (+ pushes the bottom edge away). card_tilt.gd sets it.
uniform vec2 tilt = vec2(0.0);
uniform float max_tilt_deg : hint_range(0.0, 45.0, 0.5) = 16.0;
uniform float fov_deg : hint_range(20.0, 120.0, 1.0) = 55.0;
// Extra rotation around the vertical axis in degrees: 180 shows the back. card_flip.gd animates it.
uniform float flip : hint_range(0.0, 360.0, 0.5) = 0.0;
// Room around the card (fraction of the card size) for the tilt, the shadow and outer glows.
uniform float margin : hint_range(0.0, 0.5, 0.01) = 0.14;
// Card size in local pixels; (0, 0) = use the texture size. card_tilt.gd sets it from the node (Sprite2D or Control).
uniform vec2 card_size = vec2(0.0);
uniform float corner_radius : hint_range(0.0, 0.25, 0.005) = 0.045;
uniform float hover : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float hover_brightness : hint_range(0.0, 0.5, 0.01) = 0.08;
uniform float light_strength : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float glare : hint_range(0.0, 1.0, 0.01) = 0.22;
uniform float shadow_strength : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform float shadow_softness : hint_range(0.005, 0.3, 0.005) = 0.06;
uniform vec2 shadow_offset = vec2(0.025, 0.04);
uniform sampler2D back_texture : source_color, hint_default_white, filter_linear_mipmap;
uniform vec4 back_tint : source_color = vec4(1.0);
uniform vec4 global_tint : source_color = vec4(1.0);
group_uniforms;

struct CardHit {
	vec2 uv;        // card texture UV (0..1 inside the card)
	vec2 p;         // card-plane position, card height = 1, centre = 0 (x in -aspect/2..aspect/2)
	vec2 half_size; // (aspect / 2, 0.5)
	float sd;       // signed distance to the rounded card edge (card units, < 0 inside)
	float inside;   // anti-aliased coverage 0..1
	float front;    // 1 = front face visible, 0 = back face
	vec3 n;         // card normal in view space (0,0,1 at rest)
	vec3 v;         // direction from the hit point to the camera
	vec2 view;      // n.xy scaled to about -1..1: use it to make effects follow the tilt
	float valid;    // 0 when the ray misses the plane (edge-on)
	vec2 s;         // screen position on the quad (card units)
	float edge;     // 0 at the quad border, 1 inside: fades shadow and glows before they are cut
};

float card_aspect(vec2 texture_pixel_size) {
	vec2 sz = card_size.x > 0.0 ? card_size : 1.0 / texture_pixel_size;
	return sz.x / max(sz.y, 0.0001);
}

// Call from vertex(): card_vertex(VERTEX, UV, TEXTURE_PIXEL_SIZE);
void card_vertex(inout vec2 vtx, inout vec2 uv, vec2 texture_pixel_size) {
	vec2 sz = card_size.x > 0.0 ? card_size : 1.0 / texture_pixel_size;
	vec2 c = uv - 0.5;
	vtx += c * 2.0 * margin * sz;
	uv = 0.5 + c * (1.0 + 2.0 * margin);
}

mat3 card_rotation() {
	float yaw = radians(tilt.x * max_tilt_deg + flip);
	float pitch = radians(-tilt.y * max_tilt_deg);
	float cy = cos(yaw), sy = sin(yaw), cp = cos(pitch), sp = sin(pitch);
	mat3 ry = mat3(vec3(cy, 0.0, -sy), vec3(0.0, 1.0, 0.0), vec3(sy, 0.0, cy));
	mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cp, sp), vec3(0.0, -sp, cp));
	return rx * ry;
}

float card_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Ray from the camera through screen point s (card units) onto the rotated card plane.
vec3 card_cast(vec2 s, mat3 r, float dist, out float ok) {
	vec3 cam = vec3(0.0, 0.0, dist);
	vec3 dir = vec3(s, -dist);
	vec3 n = r * vec3(0.0, 0.0, 1.0);
	float den = dot(dir, n);
	float t = -dot(cam, n) / (abs(den) < 1e-5 ? 1e-5 : den);
	ok = step(0.0, t);
	vec3 hit = cam + t * dir;
	return vec3(dot(hit, r * vec3(1.0, 0.0, 0.0)), dot(hit, r * vec3(0.0, 1.0, 0.0)), t);
}

// Call first in fragment(): CardHit h = card_hit(UV, TEXTURE_PIXEL_SIZE);
CardHit card_hit(vec2 quad_uv, vec2 texture_pixel_size) {
	CardHit h;
	float a = card_aspect(texture_pixel_size);
	h.half_size = vec2(a * 0.5, 0.5);
	h.s = (quad_uv - 0.5) * vec2(a, 1.0);
	vec2 e2 = min(quad_uv + margin, 1.0 + margin - quad_uv);   // quad_uv runs from -margin to 1 + margin
	h.edge = smoothstep(0.0, max(margin * 0.6, 0.001), min(e2.x * a, e2.y));
	mat3 r = card_rotation();
	float dist = 0.5 / tan(radians(fov_deg) * 0.5);
	float ok;
	vec3 q = card_cast(h.s, r, dist, ok);
	h.p = q.xy;
	h.valid = ok;
	h.uv = h.p / vec2(a, 1.0) + 0.5;
	h.n = r * vec3(0.0, 0.0, 1.0);
	vec3 hit = vec3(0.0, 0.0, dist) + q.z * vec3(h.s, -dist);
	h.v = normalize(vec3(0.0, 0.0, dist) - hit);
	h.front = step(0.0, dot(h.n, vec3(0.0, 0.0, dist)));
	if (h.front < 0.5) {
		h.n = -h.n;              // light the side that faces the camera
		h.uv.x = 1.0 - h.uv.x;   // the back is seen mirrored
		h.p.x = -h.p.x;
	}
	h.view = h.n.xy / max(sin(radians(max(max_tilt_deg, 1.0))), 0.05);
	h.sd = card_round_box(h.p, h.half_size, corner_radius);
	float aa = max(fwidth(h.sd), 1e-4);
	h.inside = (1.0 - smoothstep(-aa, aa, h.sd)) * ok;
	return h;
}

// Front (already sampled) or back texture at the hit point; alpha includes the rounded edge.
vec4 card_pick(vec4 front, CardHit h) {
	vec4 c = h.front > 0.5 ? front : texture(back_texture, clamp(h.uv, vec2(0.0), vec2(1.0))) * back_tint;
	c.a *= h.inside;
	return c;
}

// Use in fragment(): vec4 base = card_sample(TEXTURE, h);  (a macro, so TEXTURE is read inside fragment())
#define card_sample(TEX, H) card_pick(texture(TEX, clamp(H.uv, vec2(0.0), vec2(1.0))), H)

float card_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Diffuse light + moving glare from a fixed light (top-left), hover lift. Used by card_finish.
vec3 card_light(vec3 col, CardHit h) {
	vec3 l = normalize(vec3(-0.45, -0.6, 1.0));
	float diff = dot(h.n, l) - l.z;
	col *= 1.0 + diff * light_strength * 2.5;
	vec3 rf = reflect(-l, h.n);
	float g = pow(max(dot(rf, h.v), 0.0), 18.0);
	col += vec3(1.0, 0.97, 0.9) * g * glare;
	col *= 1.0 + hover * hover_brightness;
	col += hover * hover_brightness * 0.6 * smoothstep(-0.035, 0.0, h.sd);
	return col;
}

// Card-plane point under the shadow at this pixel (effects that cut the card can test it to cut the shadow too).
vec2 card_shadow_point(CardHit h) {
	float ok;
	vec3 q = card_cast(h.s - shadow_offset * (1.0 + hover * 0.8), card_rotation(), 0.5 / tan(radians(fov_deg) * 0.5), ok);
	return q.xy;
}

float card_shadow(CardHit h) {
	float off = 1.0 + hover * 0.8;
	float ok;
	vec3 q = card_cast(h.s - shadow_offset * off, card_rotation(), 0.5 / tan(radians(fov_deg) * 0.5), ok);
	float d = card_round_box(q.xy, h.half_size, corner_radius);
	float soft = shadow_softness * (1.0 + hover * 0.6);
	return (1.0 - smoothstep(-soft, soft, d)) * shadow_strength * ok;
}

// Final colour: card (straight alpha) over an optional outer layer (premultiplied rgb, alpha) over the shadow.
// shadow_mul scales the shadow (0..1), e.g. by how much of the card is left at card_shadow_point().
vec4 card_finish_ex(vec3 col, float alpha, CardHit h, vec4 outer, float shadow_mul) {
	col = card_light(col, h) * global_tint.rgb;
	alpha = clamp(alpha * global_tint.a, 0.0, 1.0);
	float sh = card_shadow(h) * global_tint.a * h.edge * clamp(shadow_mul, 0.0, 1.0);
	outer *= h.edge;
	// shadow (black) under the outer layer
	vec3 under = outer.rgb;
	float under_a = clamp(outer.a + sh * (1.0 - outer.a), 0.0, 1.0);
	vec3 rgb_pm = col * alpha + under * (1.0 - alpha);
	float out_a = alpha + under_a * (1.0 - alpha);
	return vec4(rgb_pm / max(out_a, 1e-4), out_a);
}

vec4 card_finish(vec3 col, float alpha, CardHit h, vec4 outer) {
	return card_finish_ex(col, alpha, h, outer, 1.0);
}

// ---------------------------------------------------------------- helpers (noise, colour)

float card_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 card_hash2(vec2 p) {
	float a = card_hash(p);
	return vec2(a, card_hash(p + a + 17.13));
}

float card_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(card_hash(i), card_hash(i + vec2(1.0, 0.0)), u.x),
			   mix(card_hash(i + vec2(0.0, 1.0)), card_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float card_fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * card_noise(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(17.1, 9.2);   // rotate each octave: no grid look
		amp *= 0.5;
	}
	return v;
}

// Voronoi: x = distance to the nearest cell point, y = distance to the edge, z = cell id (0..1).
vec3 card_voronoi(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = card_hash2(i + g);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = card_hash(i + g + 3.7);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d1, d2 - d1, id);
}

vec3 card_rgb2hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

vec3 card_hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

// Smooth rainbow (cosine palette), t in any range.
vec3 card_rainbow(float t) {
	return 0.5 + 0.5 * cos(6.28318 * (t + vec3(0.0, 0.33, 0.67)));
}

// Seconds that wrap every 1000 s (keeps float precision on long sessions).
float card_time(float t) {
	return mod(t, 1000.0);
}
