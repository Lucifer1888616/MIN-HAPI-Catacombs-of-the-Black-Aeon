shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 38.0 + TIME * 2.2) * 0.0035 * amount;
	vec3 col = texture(screen, uv).rgb;
	float edge = smoothstep(0.25, 0.75, distance(SCREEN_UV, vec2(0.5)));
	col = mix(col, vec3(0.22, 0.02, 0.3), edge * amount * 0.8);
	COLOR = vec4(col, 1.0);
}
