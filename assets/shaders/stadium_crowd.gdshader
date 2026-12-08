shader_type spatial;

uniform float u_cheer_intensity = 0.0;

varying vec3 v_col;

void vertex() {
	// INSTANCE_CUSTOM: x=phase, y=height_scale, z=team_side (0=cyan/blue, 1=magenta/red, 0.5=neutral)
	float phase = INSTANCE_CUSTOM.x;
	float h_scale = INSTANCE_CUSTOM.y;
	float team = INSTANCE_CUSTOM.z;

	float idle_bounce = abs(sin(TIME * 2.4 + phase)) * 0.08;
	float wave = sin(TIME * 8.5 + phase * 1.4) * 0.5 + 0.5;
	float cheer_jump = wave * (0.45 + 0.35 * h_scale) * u_cheer_intensity;
	float sway = sin(TIME * 3.1 + phase * 2.0) * (0.04 + 0.06 * u_cheer_intensity);

	VERTEX.y *= h_scale;
	VERTEX.y += idle_bounce + cheer_jump;
	VERTEX.x += sway;

	vec3 col_a = vec3(0.18, 0.72, 1.0);
	vec3 col_b = vec3(1.0, 0.25, 0.55);
	vec3 col_n = vec3(0.95, 0.82, 0.32);
	v_col = (team < 0.33) ? col_a : ((team > 0.66) ? col_b : col_n);
}

void fragment() {
	ALBEDO = v_col * (0.75 + 0.45 * u_cheer_intensity);
	ROUGHNESS = 0.45;
	EMISSION = v_col * (0.12 + 0.55 * u_cheer_intensity);
}
