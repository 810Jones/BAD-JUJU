shader_type canvas_item;
// Red closing in from the screen edges when life is low.
uniform float pulse = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = smoothstep(0.78, 1.5, length(p));
	float beat = mix(0.8, 0.65 + 0.35 * sin(TIME * 5.0), pulse);
	COLOR = vec4(0.42, 0.01, 0.01, d * 0.6 * beat);
}
