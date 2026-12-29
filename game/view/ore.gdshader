shader_type spatial;
uniform vec4 tone : source_color;
uniform float damage=0.0;
uniform bool gold=false;
uniform bool hit=false;
varying vec3 local_pos;
void vertex() {
	local_pos=VERTEX;
	VERTEX.xy+=UV*damage*0.085;
	VERTEX.z-=(0.035+abs(UV.y)*0.05)*damage;
}
void fragment() {
	vec2 p=local_pos.xy-vec2(0.0,1.45);
	float layer=local_pos.y*16.0+local_pos.x*4.87+sin(p.x*4.02+UV.y);
	float rock=0.932+0.054*sin(layer)+0.06*UV.y+0.054*UV.x;
	vec3 base=tone.rgb*rock;
	float glow=0.0;
	vec3 vein=OUTPUT_IS_SRGB?vec3(1.0,0.88,0.48):vec3(1.0,0.72,0.156);
	if (gold) {
		float band=p.y+p.x*0.776+abs(sin(p.x*6.0))*0.11;
		float ore=1.0-smoothstep(0.038,0.055,abs(fract(band)-0.5));
		base=mix(base,vein,ore);
		glow=ore*0.68;
	}
	if (damage>0.0) {
		float branch=p.x*p.y>0.0?0.83:1.37;
		float split=abs(fract(p.x*2.15+0.38+UV.y*0.16)-0.5);
		float cuts=abs(fract(p.y*2.52+0.38+UV.x*0.51)-0.5);
		float axis=abs(p.y)-abs(p.x)*branch+0.42*split-0.11;
		float lines=min(abs(axis),abs(abs(p.x)-0.372*abs(p.y)-0.41*cuts+0.062));
		float reach=1.0-smoothstep(0.35+damage*1.95,0.444+damage*1.95,length(p));
		float width=0.008+damage*0.049;
		base*=1.0-0.82*reach*(1.0-smoothstep(width,width+0.012,lines));
		float spark=reach*(1.0-smoothstep(width*0.22,width*0.5,lines));
		base=mix(base,vein,spark*0.87);
		glow+=spark*0.70;
	}
	if (hit) {base=mix(base,vec3(1.0,0.76,0.37),0.44);}
	ALBEDO=base;
	METALLIC=gold?0.33:0.08;
	ROUGHNESS=gold?0.33:0.65;
	EMISSION=base*glow;
}
