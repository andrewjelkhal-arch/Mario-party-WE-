shader_type spatial;
// The cable and safe share a single rigid draw. Expose only the player
// behind them, preserving the hazard's shape, height and collision cue.
// Project in the current view so that highlights can change the camera.
uniform vec4 fighters[8];
uniform int count = 0;
void vertex() {
	if (!OUTPUT_IS_SRGB) {
		vec3 c=COLOR.rgb;
		COLOR.rgb=mix(c/12.92, pow((c+0.055)/1.055,vec3(2.4)), step(vec3(0.04045),c));
	}
}
void fragment() {
	float gap=5.0;
	vec2 ray=VERTEX.xy/min(-0.01,VERTEX.z);
	for(int i=0;i<8;i++) {
		if(i>=count)break;
		vec3 p=(VIEW_MATRIX*vec4(fighters[i].xyz,1.0)).xyz;
		if(p.z<VERTEX.z+0.28) {
			gap=min(gap,length(ray*p.z-p.xy)-fighters[i].w);
		}
	}
	if(gap<0.0)discard;
	float trim=1.0-smoothstep(0.035,0.069,gap);
	vec3 line=vec3(1.,0.71,0.18);
	ALBEDO=mix(COLOR.rgb,line,trim);
	ROUGHNESS=UV.x;
	METALLIC=UV.y;
	EMISSION=COLOR.rgb*COLOR.a*2.0+1.1*trim*line;
}
