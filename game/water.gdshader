// Turns the blurry "density" image of all the particle blobs into smooth water.
// R = how much water is here, G = how fast it's moving (used for foam).
shader_type canvas_item;

uniform vec4 deep_color : source_color = vec4(0.082, 0.416, 0.839, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.122, 0.545, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.624, 0.863, 1.0, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform float threshold = 0.22;
uniform float fade = 1.0; // 0..1, lets a water layer fade in or out

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float d = t.r;
	float aa = max(fwidth(d), 0.004);
	float a = smoothstep(threshold - aa, threshold + aa, d);
	vec3 col = mix(shallow_color.rgb, deep_color.rgb, smoothstep(threshold + 0.1, 0.95, d));
	float rim = 1.0 - smoothstep(threshold, threshold + 0.10, d);
	col = mix(col, rim_color.rgb, rim * 0.7);
	float speed = t.g / max(d, 0.001);
	// Foam only where water is both fast and thin (spray), not in the whole stream.
	float thin = 1.0 - smoothstep(threshold, threshold + 0.25, d);
	col = mix(col, foam_color.rgb, clamp(speed * 1.5 - 0.6, 0.0, 1.0) * thin * 0.7);
	COLOR = vec4(col, a * fade);
}
