shader_type spatial;
// Weathered ties, broken rock bands, lantern cages and faceted crystals.
// Use local distances so color and grain travel with their physical section.
uniform vec4 mineral : source_color=vec4(0.29,0.96,1.0,1.0);
uniform vec4 bulb : source_color=vec4(1.0,0.51,0.13,1.0);
varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos=VERTEX;
	local_normal=NORMAL;
	if (!OUTPUT_IS_SRGB) {
		vec3 c=COLOR.rgb;
		COLOR.rgb=mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),c));
	}
}

void fragment() {
	vec3 base=COLOR.rgb;
	float energy=0.0;
	vec3 p=local_pos;
	if (COLOR.a>0.65) {
		base=mix(base,bulb.rgb,0.79);
		energy=2.1;
	} else if (COLOR.a>0.15) {
		float facet=0.5+0.5*local_normal.x;
		base=mix(base,mineral.rgb,0.57+0.32*facet);
		base*=0.57+0.35*p.y+0.275*facet;
		energy=0.53;
	} else if (UV.x>0.9) {
		float rock=p.y+0.13*p.x+0.19*p.z+0.12*sin(p.x*1.5+p.z*2.9);
		float fissure=abs(fract(rock*1.54)-0.5);
		float edge=1.0-smoothstep(0.0,0.035,fissure);
		float grain=0.9+0.08*sin(rock*18.9)+0.055*sin(rock*7.1);
		base*=grain-0.155*edge;
		base+=mineral.rgb*(0.015+0.062*edge)*smoothstep(3.55,3.93,abs(p.x));
	} else if (UV.y<0.1) {
		float seam=p.y*11.0+p.z*6.73+0.10*sin(p.x*2.6+p.z*8.66);
		if (abs(p.x)>3.9) {seam=p.x*8.4+p.z*13.5+0.12*sin(p.y*2.01);}
		base*=0.91+0.095*sin(seam*6.28)+0.065*sin(seam*2.047);
	}
	ALBEDO=base;
	ROUGHNESS=UV.x;
	METALLIC=UV.y;
	EMISSION=base*energy;
}
