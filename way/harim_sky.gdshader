shader_type sky;
render_mode disable_fog;
uniform sampler2D panorama : filter_linear_mipmap,repeat_enable;
uniform vec4 haze : source_color;
uniform float exposure=1.;
uniform float visibility=1.;
void sky(){
	vec3 radiance=texture(panorama,SKY_COORDS).rgb;
	vec3 clouds=exposure*radiance/(vec3(1.)+radiance);
	COLOR=mix(haze.rgb,clouds,smoothstep(.0,.34,EYEDIR.y)*visibility);
}
