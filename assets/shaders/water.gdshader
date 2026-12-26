shader_type canvas_item;
// 水面：岸上景物的倒影、水波、波光，最下面是浪線。TEXTURE 是 WaterSurface 畫好的倒影。

const float PX = 2.0;                  // 一格水波的像素數
uniform float step_time = 0.0;         // 每 0.2 秒加 1，水波一格一格動
uniform vec3 water : source_color = vec3(0.16, 0.54, 0.35);
uniform vec3 foam : source_color = vec3(0.59, 0.86, 0.71);
// 垃圾拉出水面時的波浪：從 ripple_x 往外散開。強度從 1 慢慢變成 0，0 = 沒有波浪
uniform float ripple_x = 0.0;
uniform float ripple_radius = 0.0;     // 最外圈散到多遠
uniform float ripple_power = 0.0;

// 這一點的水面起伏，-1 到 1。水面是斜著看的，所以上下的距離要拉長
float ripple_at(vec2 p, float height) {
	float d = length(vec2(p.x - ripple_x, (height - p.y) * 2.6));
	float behind = ripple_radius - d;
	if (ripple_power <= 0.0 || behind < 0.0) return 0.0;
	return sin(behind * 0.33) * ripple_power * smoothstep(0.0, 6.0, behind) * exp(-behind / 60.0);
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV * size);
	float depth = p.y / size.y;
	// 每一橫排左右錯開，越靠近浪線錯得越多
	float wave = sin(p.y * 1.7 / PX + step_time * 0.6) + sin(p.y * 0.61 / PX - step_time * 0.37);
	float ripple = ripple_at(p, size.y);
	float shift = floor(wave * (0.25 + depth * 0.85) * PX + ripple * 11.0 + 0.5);
	vec2 q = vec2(clamp(p.x + shift, 0.0, size.x - 1.0), p.y);
	vec3 col = texture(TEXTURE, (q + 0.5) / size).rgb;
	col = mix(col * vec3(0.80, 0.92, 0.94), water, 0.08 + 0.30 * depth);
	// 橫向的碎波，把倒影切開
	float drift = floor(step_time * 0.25) * (mod(p.y, 2.0) * 2.0 - 1.0);
	float cell = floor((p.x + floor(hash(vec2(p.y, 3.0)) * 40.0) + drift) / (7.0 * PX));
	float n = hash(vec2(cell + 11.0, p.y * 3.0 + 5.0));
	float flick = hash(vec2(cell, p.y + floor(step_time / 6.0 + n * 6.0) * 7.0));
	if (n > 0.86 - depth * 0.12) col = mix(col, water, 0.55);
	if (flick > 0.955 - depth * 0.03) col = mix(col, foam, 0.55);
	// 波峰亮、波谷暗
	if (ripple > 0.22) col = mix(col, foam, 0.55);
	else if (ripple < -0.22) col = mix(col, water, 0.45);
	// 岸邊的陰影
	if (p.y < PX) col *= 0.62;
	// 浪線：一段一段高低不同
	float seg = floor((p.x + step_time * 0.5) / (9.0 * PX));
	float edge = size.y - 2.0 * PX - floor(hash(vec2(seg, 9.0)) * 2.0) * PX;
	// 浪線也跟著一起一伏
	edge = min(edge - floor(ripple_at(vec2(p.x, size.y), size.y) * 3.5 + 0.5) * PX, size.y - PX);
	if (p.y >= edge) col = foam;
	COLOR = vec4(col, p.y >= edge + PX ? 0.0 : 1.0);
}
