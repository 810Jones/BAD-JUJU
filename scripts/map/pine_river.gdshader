shader_type spatial;
render_mode cull_disabled;
uniform sampler2D panorama : filter_linear_mipmap,repeat_enable;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float marsh=smoothstep(34.,72.,-local.z)*smoothstep(12.,43.,-local.x);
	ALBEDO=mix(vec3(.065,.22,.24),vec3(.12,.20,.105),marsh);
	// Reflect the same photographed sky as the ridge, using the
	// imported river surface normals and the player's viewing angle.
	vec3 r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
	vec2 sky_uv=vec2(atan(r.x,-r.z)/TAU+.5,acos(clamp(r.y,-1.,1.))/PI);
	vec3 sky=textureLod(panorama,sky_uv,2.+marsh*2.).rgb;
	float grazing=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	float sheen=(.08+.44*grazing)*(1.-marsh*.73);
	ALBEDO=mix(ALBEDO,sky/(vec3(1.)+sky),sheen);
	ALPHA=mix(.68,.81,marsh)+grazing*.15;
	ROUGHNESS=mix(.17,.48,marsh);
}
