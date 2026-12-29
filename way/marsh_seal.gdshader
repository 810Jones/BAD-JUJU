shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
// Seven concentric rings, the mark on Mara's survey cases. glow rises as the seal closes.
uniform float glow = 0.12;
void fragment(){
	float r=length(UV-0.5)*2.0;
	float band=abs(fract(r*7.5)-0.5);
	float ring=smoothstep(0.17,0.08,band)*step(r,0.94);
	ALBEDO=mix(vec3(.05,.06,.05),vec3(.30,.42,.36),glow);
	EMISSION=vec3(.25,.85,.62)*glow*(1.0+.25*sin(TIME*2.0-r*9.0));
	ROUGHNESS=.9;
	ALPHA=ring*.85;
}
