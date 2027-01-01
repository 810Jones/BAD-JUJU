shader_type spatial;
render_mode cull_disabled;
#include "res://assets/chars/wardrobe/garment.gdshaderinc"

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = dyed(t.rgb);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	ROUGHNESS = roughness;
	SPECULAR = 0.25;
}
