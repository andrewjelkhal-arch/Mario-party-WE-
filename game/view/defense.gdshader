shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, fog_disabled;
// The center stays clear, including when several fighters share the ring.
// The counter is a solid mint rim with four flashing-back chevrons. Short
// immunity on return has a broken white rim and cannot reflect an attack.
uniform bool counter=true;
uniform float remaining=1.0;
uniform vec4 mint : source_color = vec4(0.16,1.0,0.83,1.0);
uniform vec4 pearl : source_color = vec4(0.73,0.87,1.0,1.0);
void fragment() {
	vec3 n=normalize(NORMAL);
	float f=clamp(dot(n,normalize(VIEW)),0.,1.);
	float radius=sqrt(max(0.,1.-f*f));
	float angle=atan(n.y,n.x+0.00001)*0.159154943;
	float edge=smoothstep(0.85,0.935,radius);
	float haze=0.042+0.22*pow(1.-f,2.3);
	vec3 tint=mix(pearl.rgb,vec3(1.),0.43);
	float strength=haze;
	if(counter) {
		float arrow=abs(fract(angle*4.0+0.5)-0.5);
		float ridge=radius+arrow*0.93;
		float v=(1.0-smoothstep(0.038,0.067,abs(ridge-0.805)))*(1.-smoothstep(0.119,0.158,arrow));
		float innerrim=1.0-smoothstep(0.009,0.023,abs(radius-(0.866-0.14*remaining)));
		tint=mix(mint.rgb,vec3(0.87,1.,0.96),max(v,edge*0.45));
		strength+=0.74*edge+0.72*v+0.26*innerrim;
	} else {
		float tiles=1.0-smoothstep(0.255,0.367,abs(fract(angle*14.)-0.5));
		strength+=edge*(0.15+0.72*tiles)*smoothstep(0.,0.20,remaining);
	}
	ALBEDO=tint;
	ALPHA=clamp(strength,0.,0.94);
}
