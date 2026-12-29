shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform float progress : hint_range(0,1) = 0.0;
void fragment(){
	vec2 p = (UV-0.5)*2.0;
	float r = length(p);
	float a = fract(atan(p.y,p.x)*0.159155+0.25);
	float edge = max(0.012,fwidth(r)*0.63);
	float crossbar = abs(abs(p.x)-abs(p.y));
	float cut = (1.0-smoothstep(0.093,0.093+edge,crossbar))*(1.0-smoothstep(0.45,0.45+edge,r));
	vec3 ink = vec3(0.078,0.008,0.016);
	vec3 paint = mix(vec3(1.0,0.12,0.025),vec3(1.0,0.61,0.055),step(a,progress));
	float ring = smoothstep(0.715,0.715+edge,r);
	vec3 shade = mix(ink,paint,ring);
	shade = mix(shade,vec3(1.0,0.505,0.177),cut);
	ALBEDO=OUTPUT_IS_SRGB ? pow(shade,vec3(1.0/2.2)) : shade;
	ALPHA=(1.0-smoothstep(0.96-edge,0.96+edge,r))*clamp(0.72+ring+cut,0.0,1.0);
}
