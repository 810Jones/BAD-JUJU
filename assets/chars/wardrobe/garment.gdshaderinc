// Shared by every wardrobe item. dye (linear) replaces the cloth's own average colour (ref) and keeps its weave,
// folds and stitching as light and dark. dye_amount 0 shows the item as its maker painted it.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal = false;
uniform vec3 dye = vec3(1.0);
uniform vec3 ref = vec3(0.5);
uniform float dye_amount : hint_range(0.0, 1.0) = 0.0;
uniform float gain = 0.75; // how light the dye sits against its swatch
uniform float roughness = 0.85;
uniform float hit = 0.0;

vec3 dyed(vec3 c) {
	vec3 w = vec3(0.299, 0.587, 0.114);
	float shade = dot(c, w) / max(dot(ref, w), 0.01);
	// The game's colour grading pushes saturation hard, so dyes start a little greyer than their swatch.
	vec3 soft = mix(dye, vec3(dot(dye, w)), 0.2);
	vec3 cloth = soft * gain * clamp(pow(shade, 0.7), 0.0, 1.8);
	vec3 own = mix(c, cloth, dye_amount);
	return mix(min(own, vec3(0.88)), vec3(0.84, 0.15, 0.07), hit * 0.65);
}
