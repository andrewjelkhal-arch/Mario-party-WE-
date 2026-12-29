shader_type spatial;
void vertex() {
	if (!OUTPUT_IS_SRGB) {
		vec3 c=COLOR.rgb;
		COLOR.rgb=mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),c));
	}
}
void fragment() {
	ALBEDO=COLOR.rgb;
	ROUGHNESS=0.64;
	EMISSION=COLOR.rgb*0.62;
}
