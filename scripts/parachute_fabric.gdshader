shader_type spatial;
render_mode cull_disabled;

uniform vec4 fabric_color : source_color = vec4(1.0);
uniform float flight_time = 0.0;
uniform float tension_wave = 0.0;

void vertex() {
	// Keep the outer attachment points fixed while the center cells breathe.
	float envelope = max(0.0, 1.0 - abs(VERTEX.x) / 1.58);
	float ripple = sin(flight_time * 4.1 + VERTEX.x * 2.4 + VERTEX.z * 3.2);
	VERTEX.y += tension_wave * envelope * ripple;
}

void fragment() {
	float cell = fract(UV.x * 12.0);
	float seam = smoothstep(0.0, 0.075, min(cell, 1.0 - cell));
	float hem = smoothstep(0.0, 0.035, min(UV.y, 1.0 - UV.y));
	float light_rib = 0.84 + 0.16 * sin(cell * PI);
	ALBEDO = fabric_color.rgb * mix(0.56, light_rib, seam * hem);
	ROUGHNESS = 0.91;
}
