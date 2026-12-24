shader_type canvas_item;
// Living figure: it breathes, lights up when hit and dissolves when it dies.

uniform float sway = 1.0;
uniform float phase = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.85, 0.8, 1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float freeze : hint_range(0.0, 1.0) = 0.0;

// In fragment(), COLOR already includes the texture: keep the vertex colour.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float height = 1.0 - UV.y;
	float t = TIME * 1.7 + phase;
	vec2 uv = UV;
	uv.x += sin(t + height * 2.2) * 0.011 * height * sway;
	uv.y -= (sin(t * 0.9) * 0.5 + 0.5) * 0.012 * height * sway;
	vec4 color = texture(TEXTURE, clamp(uv, 0.0, 1.0));
	float grey = dot(color.rgb, vec3(0.3, 0.6, 0.1));
	color.rgb = mix(color.rgb, vec3(grey) * vec3(0.8, 0.95, 1.1), freeze * 0.7);
	color.rgb = mix(color.rgb, flash_color.rgb, flash);
	if (dissolve > 0.0) {
		float n = noise(UV * 22.0) * 0.75 + UV.y * 0.25;
		float edge = n - dissolve * 1.15;
		color.rgb = mix(vec3(0.75, 0.08, 0.04), color.rgb, smoothstep(0.0, 0.12, edge));
		color.a *= step(0.0, edge);
	}
	COLOR = vec4(color.rgb * 1.12, color.a) * tint;
}
