shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Kenney Particle Pack uses intensity on black. Read that as coverage.
uniform sampler2D sprite : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]);
}
void fragment() {
	vec4 pixel = texture(sprite, UV);
	ALBEDO = tint.rgb;
	ALPHA = max(pixel.r, max(pixel.g, pixel.b)) * pixel.a * tint.a;
}
