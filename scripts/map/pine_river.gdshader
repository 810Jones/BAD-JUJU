shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float marsh=smoothstep(34.,72.,-local.z)*smoothstep(12.,43.,-local.x);
	ALBEDO=mix(vec3(.018,.084,.09),vec3(.046,.065,.019),marsh);
	ALPHA=mix(.69,.89,marsh);
	ROUGHNESS=mix(.17,.48,marsh);
}
