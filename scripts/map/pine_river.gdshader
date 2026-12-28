shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float marsh=smoothstep(34.,72.,-local.z)*smoothstep(12.,43.,-local.x);
	ALBEDO=mix(vec3(.065,.22,.24),vec3(.12,.20,.105),marsh);
	EMISSION=ALBEDO*.24;
	ALPHA=mix(.62,.76,marsh);
	ROUGHNESS=mix(.17,.48,marsh);
}
