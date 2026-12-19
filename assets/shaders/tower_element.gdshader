shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

// Dauerhafte eeve-Effekttower (tower_element_fx.gd). kind wählt die Form, part den Teil (Kern, Wand, Becken …).
// height: Höhe des Meshes in lokalen Einheiten, damit Verläufe unabhängig von der UV-Aufteilung der Zylinder sind.
uniform int kind = 0;
uniform int part = 0;
uniform vec4 tint : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform float phase = 0.0;
uniform float height = 1.0;
varying vec3 local_pos;
varying vec3 origin;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.6 + noise(p * 2.3 + 7.1) * 0.4; }

void vertex() {
	local_pos = VERTEX;
	origin = MODEL_MATRIX[3].xyz;
	float h = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
	if (kind <= 1) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
	if (kind == 2) { // Tornado: verdrehter Trichter, schwankt oben stärker; der Kern dreht gegenläufig
		float a = (part == 0 ? 1.0 : -1.6) * TIME * 2.6 + VERTEX.y * 6.0;
		VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz;
		VERTEX.x += sin(TIME * 1.3 + h * 2.5) * 0.05 * h * h;
		VERTEX.z += cos(TIME * 1.1 + h * 2.0) * 0.04 * h * h;
	}
	if (kind == 5 && part == 0) { // periodische Wassersäule, zwischen 45 und 100 Prozent Höhe
		VERTEX.y = (h * (0.72 + sin(TIME * 2.0 + phase) * 0.28) - 0.5) * height;
	}
}

void fragment() {
	float t = TIME + phase;
	vec2 p = UV * 2.0 - 1.0;
	float h = clamp(local_pos.y / height + 0.5, 0.0, 1.0);
	float ang = atan(local_pos.z, local_pos.x) / 6.2831853 + 0.5;
	float alpha = 0.0;
	vec3 col = tint.rgb;
	float glow = 0.0;
	if (kind <= 1) { // Wolken-Billboards: hell oben, dunkle Unterseite, Noise je Billboard versetzt
		vec2 q = UV * vec2(3.2, 2.2) + origin.xz * 3.7 + vec2(t * 0.12, -t * 0.05);
		float n = fbm(q);
		float body = smoothstep(1.0, 0.25, length(p * vec2(1.0, 1.25)));
		alpha = body * smoothstep(0.25, 0.62, n + body * 0.25) * 0.92;
		float lit = mix(1.25, 0.38, smoothstep(0.15, 0.95, UV.y)) * (0.8 + n * 0.4);
		col = tint.rgb * lit;
		if (kind == 0) {
			float flash = pow(max(0.0, sin(t * 3.3 + origin.x * 9.0)), 48.0);
			col += vec3(0.75, 0.88, 1.0) * flash * (1.0 - UV.y) * 1.6;
		} else {
			col += vec3(1.0, 0.95, 0.7) * 0.25 * (1.0 - UV.y);
		}
	} else if (kind == 2) { // Tornado: dunkel und dicht am Boden, nach oben heller, laufende Staubbänder
		float band = sin(ang * 6.2831853 * 3.0 + h * 16.0 - t * 9.0) * 0.5 + 0.5;
		float n = noise(vec2(ang * 14.0, h * 9.0 - t * 2.5));
		vec3 dark = tint.rgb * 0.28;
		vec3 light = mix(tint.rgb, vec3(1.0), 0.55) * 1.15;
		col = mix(dark, light, smoothstep(0.0, 0.95, h)) * (0.65 + band * 0.55 + n * 0.2);
		alpha = (0.45 + band * 0.4 + n * 0.15) * smoothstep(0.0, 0.08, h) * smoothstep(1.0, 0.86, h);
		if (part == 1) { // dichter, dunkler Kern
			col = mix(tint.rgb * 0.2, tint.rgb * 0.7, h) * (0.8 + n * 0.4);
			alpha = (0.6 + n * 0.3) * smoothstep(0.0, 0.05, h) * smoothstep(1.0, 0.7, h);
		} else if (part == 2) { // aufgewirbelter Staub am Fuß
			float r = length(p);
			float swirl = sin(atan(p.y, p.x) * 5.0 + r * 10.0 - t * 6.0) * 0.5 + 0.5;
			col = tint.rgb * (0.45 + swirl * 0.35);
			alpha = smoothstep(1.0, 0.35, r) * smoothstep(0.05, 0.3, r) * (0.25 + swirl * 0.45);
		}
	} else if (kind == 3) { // Mahlstrom: Spiralscheibe mit dunkler Mitte, dazu ein Trichterrand mit Gischt
		if (part == 0) {
			float r = length(p);
			float spiral = sin(atan(p.y, p.x) * 4.0 + r * 18.0 - t * 4.0);
			float s = smoothstep(0.0, 1.0, spiral);
			col = mix(tint.rgb * 0.18, tint.rgb * 1.15, smoothstep(0.05, 0.85, r)) + vec3(0.6) * pow(s, 6.0) * r;
			alpha = smoothstep(1.0, 0.8, r) * (0.55 + 0.4 * s);
		} else {
			float stripes = sin(ang * 6.2831853 * 4.0 + h * 9.0 - t * 5.0) * 0.5 + 0.5;
			col = mix(tint.rgb * 0.25, mix(tint.rgb, vec3(1.0), 0.5), h) * (0.7 + stripes * 0.5);
			col += vec3(0.8) * smoothstep(0.82, 1.0, h) * (0.5 + stripes * 0.5);
			alpha = (0.35 + stripes * 0.45) * smoothstep(0.0, 0.25, h) * smoothstep(1.0, 0.92, h);
		}
	} else if (kind == 4) { // Kugelblitz: zuckende Linien auf der Oberfläche
		float arc = pow(max(0.0, sin(UV.x * 38.0 + sin(UV.y * 25.0 + floor(t * 10.0)) * 2.0)), 18.0);
		alpha = 0.3 + arc * 0.65;
		col = tint.rgb * 0.8 + vec3(arc * 1.4);
		glow = arc * 2.0;
	} else if (kind == 5) { // Geysir: tiefblaue Säule, nach oben schäumend weiß; part 1 = Becken am Boden
		if (part == 0) {
			float n = noise(vec2(ang * 16.0, h * 7.0 - t * 4.5));
			float streak = pow(max(0.0, sin(ang * 6.2831853 * 5.0 + h * 20.0 - t * 12.0)), 6.0);
			float foam = smoothstep(0.55, 1.0, h) * (0.5 + n * 0.5);
			col = mix(tint.rgb * 0.45, tint.rgb * 1.1, h) + vec3(streak * 0.6);
			col = mix(col, vec3(0.95, 0.98, 1.0), foam);
			alpha = (0.45 + n * 0.35 + streak * 0.2 + foam * 0.3) * smoothstep(0.0, 0.1, h) * smoothstep(1.0, 0.9, h);
		} else {
			float r = length(p);
			float ripple = sin(r * 22.0 - t * 6.0) * 0.5 + 0.5;
			col = mix(tint.rgb * 0.35, mix(tint.rgb, vec3(1.0), 0.6), ripple * smoothstep(0.2, 0.9, r));
			alpha = smoothstep(1.0, 0.8, r) * (0.45 + ripple * 0.35);
		}
	} else if (kind == 6 && part == 0) { // Blitzfeld: Bodenscheibe mit radialen Bögen
		float r = length(p);
		float arc = pow(max(0.0, sin(atan(p.y, p.x) * 9.0 + sin(r * 25.0 + floor(t * 8.0)) * 0.7)), 22.0);
		alpha = smoothstep(1.0, 0.75, r) * (arc + 0.3);
		col = mix(tint.rgb * 0.3, tint.rgb, smoothstep(0.0, 0.8, r)) + vec3(arc);
		glow = arc;
	} else { // Blitzfeld, stehende Bögen: zackiger Bogen über dem Boden, flackert je Fläche versetzt
		float u = UV.x;
		float step_t = floor(t * 9.0 + float(part) * 3.0);
		float jag = (noise(vec2(u * 14.0, step_t)) - 0.5) * 0.22;
		float y = sin(3.1415927 * u) * (0.55 + hash(vec2(step_t, float(part))) * 0.35) + jag;
		float d = abs((1.0 - UV.y) - y);
		float on = step(0.35, hash(vec2(step_t * 1.7, float(part) + 3.0)));
		float core = smoothstep(0.035, 0.0, d);
		float halo = smoothstep(0.18, 0.0, d) * 0.45;
		col = mix(tint.rgb, vec3(1.0), core) * (1.0 + core);
		alpha = (core + halo) * on * smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.92, u);
		glow = core * on;
	}
	ALBEDO = col + vec3(glow * 0.5);
	ALPHA = clamp(alpha, 0.0, 1.0) * tint.a;
}
