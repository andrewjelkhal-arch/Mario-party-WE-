shader_type spatial;
render_mode unshaded;
// Small, sharply cut facets read in quarter-screen. The mint highlights
// track the eye under the vault's strip lights as the stone turns.
varying vec3 local_pos;

void vertex() {
	local_pos=VERTEX;
	if (!OUTPUT_IS_SRGB) {
		vec3 c=COLOR.rgb;
		COLOR.rgb=mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),c));
	}
}

void fragment() {
	vec3 reflected=reflect(-VIEW,NORMAL);
	vec3 lines=vec3(UV,1.0-UV.x-UV.y);
	vec3 distances=lines/max(fwidth(lines),vec3(0.00001));
	float edge=1.0-smoothstep(0.18,1.07,min(min(distances.x,distances.y),distances.z));
	float strip=abs(dot(reflected,vec3(0.876,0.373,0.297))-0.57);
	float hard=1.0-smoothstep(0.022,0.066,strip);
	float glint=pow(clamp(dot(reflected,vec3(-0.664,0.45,-0.593)),0.0,1.0),16.0);
	float cold=smoothstep(-0.68,0.39,reflected.y);
	float base=0.8+0.26*cold+0.21*smoothstep(-1.05,0.25,local_pos.y);
	vec3 mint=OUTPUT_IS_SRGB?vec3(0.56,1.0,0.87):vec3(0.27,1.0,0.73);
	vec3 color=COLOR.rgb*base+mint*(0.11*cold+0.32*glint);
	color=mix(color,vec3(1.0,1.38,1.13),hard*0.64);
	ALBEDO=mix(color,mint*1.45,edge*(0.39+0.33*cold));
}
