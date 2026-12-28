class_name Mats
extends RefCounted
## Shared materials: scanned CC0 surfaces, plus monsoon wetness and grime.

const WALL := """
shader_type spatial;
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = UV * 0.3;
	vec3 t = texture(diff, uv).rgb;
	float l = dot(t, vec3(0.333));
	float streak = texture(grime, vec2(UV.x * 0.11, UV.y * 0.012)).r;
	float blotch = texture(grime, UV * 0.021).r;
	float dirt = smoothstep(0.42, 0.75, streak * 0.6 + blotch * 0.5);
	float foot = 1.0 - smoothstep(0.0, 1.6, wp.y);
	vec3 c = COLOR.rgb * mix(0.55, 1.35, l);
	c = mix(c, c * vec3(0.30, 0.31, 0.29), dirt * 0.75);
	ALBEDO = c * mix(1.0, 0.45, foot);
	vec3 a = texture(arm, uv).rgb;
	AO = a.r;
	ROUGHNESS = mix(a.g, 0.45, dirt * 0.4 + foot * 0.4);
	NORMAL_MAP = texture(nor, uv).rgb;
}
"""

const WET := """
shader_type spatial;
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.25;
uniform float puddles = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 ripple(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5);
	float age = fract(t + h);
	float d = length(f);
	float w = sin((d - age * 0.5) * 60.0) * smoothstep(0.08, 0.0, abs(d - age * 0.5)) * (1.0 - age);
	return normalize(f + 0.0001) * w;
}
void fragment() {
	vec2 uv = wp.xz * scale;
	vec3 t = texture(diff, uv).rgb * tint;
	float n = texture(grime, wp.xz * 0.035).r * 0.65 + texture(grime, wp.zx * 0.011).r * 0.35;
	float p = smoothstep(0.50, 0.58, n) * puddles;
	float big = texture(grime, wp.xz * 0.006).r;
	ALBEDO = t * mix(0.62, 0.30, p) * mix(0.8, 1.15, big);
	vec3 a = texture(arm, uv).rgb;
	AO = mix(a.r, 1.0, p);
	ROUGHNESS = mix(a.g * 0.62, 0.04, p);
	SPECULAR = 0.55;
	vec3 nm = texture(nor, uv).rgb;
	vec2 r = (ripple(wp.xz * 3.1, TIME * 1.1) + ripple(wp.xz * 4.3 + 7.0, TIME * 1.4)) * 0.16;
	NORMAL_MAP = mix(nm, vec3(0.5 + r.x, 0.5 + r.y, 1.0), p);
}
"""

## Rocketbox people: skin tone, hair and cloth are recoloured per character.
const PERSON := """
shader_type spatial;
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 skin : source_color = vec3(0.66, 0.50, 0.40);
uniform vec3 dye : source_color = vec3(1.0);
uniform float dye_dark = 0.0;
uniform bool head = false;
uniform bool tailored = false;      // Wardrobe: replace the printed clothes with plain dyed cloth
uniform vec3 dye_legs : source_color = vec3(1.0);
uniform float skin_to = 0.56;
uniform float legs_from = 0.56;
uniform float lift = 1.0;
void fragment() {
	vec3 t = texture(diff, UV).rgb;
	float mx = max(t.r, max(t.g, t.b));
	float mn = min(t.r, min(t.g, t.b));
	float sat = (mx - mn) / max(mx, 0.001);
	float is_skin = smoothstep(0.10, 0.20, t.r) * smoothstep(0.02, 0.06, t.r - t.g) * smoothstep(0.0, 0.03, t.g - t.b) * smoothstep(0.25, 0.4, sat);
	if (head) {      // a face is all skin except dark hair and the whites of the eyes
		float lum = dot(t, vec3(0.3, 0.55, 0.15));
		float white = smoothstep(0.35, 0.55, lum) * (1.0 - smoothstep(0.10, 0.20, sat));
		is_skin = smoothstep(0.07, 0.19, lum) * (1.0 - white);
	}
	vec3 cloth = head ? t * mix(0.16, 0.8, smoothstep(0.62, 0.78, mx)) : t * dye;
	// this body's shirt and sleeves have their own islands in the texture sheet
	float shirt = max(step(0.32, UV.x) * step(UV.x, 0.68), step(0.43, UV.y) * step(UV.y, 0.605));
	if (!head && dye_dark > 0.0) cloth = mix(t * vec3(0.55, 0.58, 0.66), dye * (0.25 + 5.0 * mx), shirt);
	if (tailored && !head) {
		bool side = UV.x < 0.335 || UV.x > 0.665;
		if (!side || UV.y > skin_to) is_skin = 0.0;
		vec3 plain = side && UV.y > legs_from ? dye_legs : dye;
		float shade = lift > 1.5 ? 0.35 + 1.5 * mx : 0.9;
		if (!(side && UV.y < 0.31)) cloth = plain * shade;
	}
	ALBEDO = mix(cloth, t * skin, is_skin);
	ROUGHNESS = mix(0.85, 0.52, is_skin);
	SPECULAR = 0.4;
	SSS_STRENGTH = is_skin * 0.15;
	NORMAL_MAP = texture(nor, UV).rgb;
}
"""

static var cache := {}
static var _grime: NoiseTexture2D

static func grime() -> NoiseTexture2D:
	if _grime == null:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.012
		n.fractal_octaves = 5
		_grime = NoiseTexture2D.new()
		_grime.width = 512
		_grime.height = 512
		_grime.seamless = true
		_grime.generate_mipmaps = true
		_grime.noise = n
	return _grime

static func shader(code: String) -> Shader:
	if not cache.has(code):
		var s := Shader.new()
		s.code = code
		cache[code] = s
	return cache[code]

static func scanned(code: String, tex: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(code)
	for k in ["diff", "nor", "arm"]:
		m.set_shader_parameter(k, load("res://textures/%s_%s.jpg" % [tex, k]))
	m.set_shader_parameter("grime", grime())
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

## Plain surface that takes its colour from the vertices.
static func plain(rough := 0.7, metal := 0.0, glow := 0.0, col := Color.WHITE) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [rough, metal, glow, col]
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		cache[key] = m
	return cache[key]

static func textured(tex: String, scale: float, metal := 0.0) -> StandardMaterial3D:
	var key := "t%s%s" % [tex, scale]
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://textures/%s_diff.jpg" % tex)
		m.normal_enabled = true
		m.normal_texture = load("res://textures/%s_nor.jpg" % tex)
		m.roughness = 0.6
		m.metallic = metal
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.uv1_scale = Vector3(scale, scale, scale)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		cache[key] = m
	return cache[key]
