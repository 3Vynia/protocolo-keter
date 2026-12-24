shader_type canvas_item;
// Full-screen atmosphere: grain, dark edges, madness and blinking.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float madness : hint_range(0.0, 1.0) = 0.0;
uniform float eyelids : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.0);
uniform float grain = 0.05;
// With "reduce motion" madness ripples and flickers much less.
uniform float madness_scale = 1.0;
// Signal lost: the image loses its colour and interference bands cut through it.
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float interference : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// Horizontal bands that shift, like a camera losing its signal.
	float band = step(0.82, hash(vec2(floor(uv.y * 38.0), floor(TIME * 14.0))));
	uv.x += band * (hash(vec2(floor(uv.y * 38.0), floor(TIME * 23.0))) - 0.5) * 0.06 * interference;
	float mad = madness * madness_scale;
	vec2 center = uv - 0.5;
	// The image only ripples towards the edges: the text in the middle stays readable.
	float border = smoothstep(0.2, 0.75, length(center));
	uv += vec2(sin(uv.y * 18.0 + TIME * 1.3), cos(uv.x * 15.0 + TIME)) * 0.0022 * mad * border;
	float split = 0.0011 * mad * border;
	vec3 color = vec3(texture(screen, uv + vec2(split, 0.0)).r, texture(screen, uv).g,
			texture(screen, uv - vec2(split, 0.0)).b);
	color += (hash(uv * 900.0 + fract(TIME)) - 0.5) * grain * (1.0 + mad);
	float pulse = 0.85 + 0.15 * sin(TIME * 2.4);
	color = mix(color, color * vec3(0.75, 0.35, 0.6), border * mad * pulse);
	color *= 1.0 - 0.35 * border;
	float gray = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(gray) * vec3(0.92, 0.95, 1.0), desaturate);
	color += (hash(uv * 600.0 + fract(TIME * 3.1)) - 0.5) * 0.45 * interference;
	color *= 1.0 - 0.18 * interference * step(0.5, fract(uv.y * 240.0));
	color = mix(color, tint.rgb, tint.a);
	float lid = abs(center.y) * 2.0 + center.x * center.x * 0.35;
	color *= 1.0 - smoothstep(1.02 - eyelids * 1.15, 1.06 - eyelids * 1.1, lid) * step(0.001, eyelids);
	COLOR = vec4(color, 1.0);
}
