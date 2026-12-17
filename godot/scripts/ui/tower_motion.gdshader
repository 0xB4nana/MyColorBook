shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform int kind;
uniform float recoil;
uniform float aim_angle;
uniform vec4 pigment : source_color;

void vertex() {
	// Match Sprite3D's facing and preserve the scale of promoted towers.
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	facing[0].xyz *= length(MODEL_MATRIX[0].xyz);
	facing[1].xyz *= length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}

void fragment() {
	vec2 uv = UV;
	float pulse = sin(recoil * PI);
	float top = 1.0 - smoothstep(0.24, 0.51, uv.y);
	float glow = pulse * top;
	if (kind == 2) {
		// The pair of bells swing under a fixed roof.
		vec2 d = uv - vec2(0.5, 0.43);
		float mask = (1.0 - smoothstep(0.21, 0.285, abs(d.x))) *
			smoothstep(-0.04, 0.05, d.y) * (1.0 - smoothstep(0.16, 0.22, d.y));
		uv.x -= sin(recoil * TAU) * mask * 0.076;
		glow *= mask;
	} else if (kind == 4 || kind == 6 || kind == 9) {
		// Only the top mechanism slides in its housing.
		float dir = kind == 4 ? 1.0 : -1.0;
		float mount = 1.0 - smoothstep(0.23, 0.40, uv.y);
		uv += vec2(0.069 * dir, -0.028) * pulse * mount;
	} else if (kind == 3 || kind == 11) {
		uv.y += pulse * 0.048 * (1.0 - smoothstep(0.13, 0.28, uv.y));
	} else if (kind == 7 || kind == 10) {
		uv.x += sin(uv.y * 13.0 + recoil * TAU) * pulse * top * 0.036;
	} else if (kind == 8 || kind == 12) {
		glow = pulse * (1.0 - smoothstep(0.01, 0.16, abs(uv.y - recoil * 0.85)));
	} else {
		glow = pulse * (1.0 - smoothstep(0.045, 0.14, distance(uv, vec2(0.52, 0.49))));
	}
	vec4 tex = texture(art, uv);
	if (kind == 5) {
		// Turn the crossbow about its turret while keeping the stone shaft fixed.
		vec2 pivot = vec2(0.50, 0.29);
		vec2 d = uv - pivot;
		float cs = cos(aim_angle);
		float sn = sin(aim_angle);
		vec2 source = pivot + vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y);
		vec4 bow = texture(art, source);
		float bow_region = 1.0 - smoothstep(0.245, 0.30, source.y);
		float fixed_region = smoothstep(0.245, 0.30, uv.y);
		tex.a *= fixed_region;
		tex = mix(tex, bow, bow.a * bow_region);
		tex.rgb += pigment.rgb * glow * bow_region * 0.12;
	}
	ALBEDO = tex.rgb * COLOR.rgb + (pigment.rgb + vec3(0.24)) * glow * 0.58;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.40;
}
