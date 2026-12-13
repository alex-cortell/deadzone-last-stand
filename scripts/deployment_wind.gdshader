shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float elapsed;
uniform float strength;
uniform float glide;

void vertex() {
	float travel = fract(UV2.x + elapsed) * 7.0 - 3.2;
	VERTEX.y = travel + VERTEX.y * mix(1.0, 0.48, glide);
}

void fragment() {
	float taper = sin(UV.y * PI);
	ALBEDO = vec3(0.82, 0.89, 0.94);
	ALPHA = strength * taper * taper * (1.0 - abs(UV.x * 2.0 - 1.0));
}
