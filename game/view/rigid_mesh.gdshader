shader_type spatial;
// Painted primitives joined into one rigid part. Carry the material
// parameters per vertex so a lapel and a brass button share one draw.
void vertex() {
	if (!OUTPUT_IS_SRGB) {
		vec3 c=COLOR.rgb;
		COLOR.rgb = mix(c/12.92, pow((c+0.055)/1.055,vec3(2.4)), step(vec3(0.04045),c));
	}
}
void fragment() {
	ALBEDO=COLOR.rgb;
	ROUGHNESS=UV.x;
	METALLIC=UV.y;
	EMISSION=COLOR.rgb*COLOR.a*2.0;
}
