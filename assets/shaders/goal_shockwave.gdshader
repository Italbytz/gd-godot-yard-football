shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform float u_progress = 0.0;
uniform vec3 u_color : source_color = vec3(0.2, 0.85, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float radius = mix(0.06, 0.94, u_progress);
	float thickness = mix(0.14, 0.04, u_progress);
	float ring = exp(-pow((r - radius) / thickness, 2.0));
	float fade = pow(1.0 - u_progress, 1.3);
	vec3 col = mix(u_color, vec3(1.0, 0.96, 0.85), ring * 0.65) * ring * 2.1 * fade;
	ALBEDO = col;
	ALPHA = clamp(ring * fade, 0.0, 0.95);
}
