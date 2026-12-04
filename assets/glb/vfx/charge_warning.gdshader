shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec2 start_xz;
uniform vec2 direction_xz;
uniform float travel_length;
uniform float radius;
uniform bool use_art = true;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 offset = world_xz - start_xz;
	float along = clamp(dot(offset, direction_xz), 0.0, travel_length);
	float edge = radius - length(offset - direction_xz * along);
	if (edge < 0.0) {
		discard;
	}
	vec4 tint = use_art ? COLOR : vec4(1.0, 0.28, 0.2, 0.30);
	float border = 1.0 - smoothstep(0.045, 0.12, edge);
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.55, 0.26), border);
	ALPHA = mix(tint.a, 0.82, border);
}
