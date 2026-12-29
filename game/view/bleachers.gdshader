shader_type spatial;
render_mode unshaded;
uniform float clock=0.0;
uniform float nearby=0.0;
uniform float delay=0.0;
uniform bool night=false;
void vertex() {
	float group=sin(5.5*clock+delay+VERTEX.x*0.84)*0.5+0.5;
	float spring=sin(clock*6.15+UV.x+delay);
	float wave=group*group*nearby;
	VERTEX.y+=UV.y*(0.031*(1.0+spring)+0.199*wave);
	VERTEX.x+=UV.y*spring*(0.014+wave*0.037);
	vec3 c=COLOR.rgb;
	vec3 lit=mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),c));
	float beam=dot(NORMAL,vec3(0.33,0.83,0.45));
	vec3 sky=night ? vec3(0.93,0.69,0.99) : vec3(0.81,0.94,1.0);
	vec3 stage=night ? vec3(0.02,0.013,0.041) : vec3(0.011,0.037,0.051);
	lit=stage+lit*(0.746+wave*0.209)*sky*(0.54+0.49*beam);
	COLOR.rgb=OUTPUT_IS_SRGB?pow(lit,vec3(1.0/2.2)):lit;
}
void fragment(){
	ALBEDO=COLOR.rgb;
}
