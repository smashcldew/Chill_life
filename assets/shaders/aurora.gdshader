shader_type canvas_item;
// 極光：三道光簾疊在星空上，慢慢飄動。顏色和透明度都分成幾階再抖動銜接，看起來才像像素畫。

uniform float seconds = 0.0;
uniform vec2 size = vec2(480.0, 112.0);

// 一道光簾：下緣是一條慢慢起伏的曲線，往上散開成一束一束的光
// 下緣 = 起點高度 + 斜度 * x，再加上起伏
struct Curtain {
	float y;        // 左邊的下緣高度
	float slope;    // 往右每 480 像素下降多少
	float swing;    // 起伏多高
	float wave;     // 起伏多寬
	float tall;     // 光往上延伸多高
	float lean;     // 往上時往左傾斜多少
	float from;     // 左右兩端從哪裡開始淡出
	float to;
	float fade;
	float speed;
	float power;
	float rays;     // 光束多明顯
};

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int table[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return float(table[y * 4 + x]) / 16.0;
}

float edge_of(Curtain c, float x, float t) {
	return c.y + c.slope * x / 480.0
			+ c.swing * sin(x / c.wave + t * c.speed)
			+ c.swing * 0.45 * sin(x / c.wave * 2.3 - t * c.speed * 0.7 + 1.7);
}

// x = 亮度，y = 離下緣多高（0 到 1）
vec2 light_of(Curtain c, vec2 p, float t) {
	// 光束是斜的：往上走時，對應到下緣更右邊的地方
	float x = p.x + (edge_of(c, p.x, t) - p.y) * c.lean;
	float up = edge_of(c, x, t) - p.y;
	float drift = t * c.speed;
	float ray = noise(x * 0.16 + drift * 1.1) * 0.55 + noise(x * 0.055 - drift * 0.8 + 9.0) * 0.45;
	float tall = c.tall * mix(0.75, 0.5 + ray, c.rays);
	float u = up / tall;
	float body = smoothstep(-9.0, 5.0, up) * pow(clamp(1.0 - u, 0.0, 1.0), 1.5);
	// 一段亮一段暗，慢慢移動
	float patch_light = 0.35 + 1.0 * noise(x * 0.014 - drift * 0.55 + c.y);
	float ends = smoothstep(c.from, c.from + c.fade, x) * (1.0 - smoothstep(c.to - c.fade, c.to, x));
	return vec2(body * ends * c.power * patch_light * mix(1.0, 0.45 + ray * 1.1, c.rays), clamp(u, 0.0, 1.0));
}

void fragment() {
	vec2 p = floor(UV * size);
	float t = seconds;
	// 主要的一道：從左上往右下延伸
	vec2 a = light_of(Curtain(20.0, 66.0, 7.0, 62.0, 52.0, 0.35, -90.0, 350.0, 110.0, 0.075, 0.95, 0.7), p, t);
	// 右邊一束一束、最高的光簾，頂端帶紫色
	vec2 b = light_of(Curtain(40.0, 44.0, 6.0, 37.0, 74.0, 0.42, 236.0, 520.0, 70.0, 0.06, 1.05, 1.0), p, t + 40.0);
	// 後面低低的一片，比較淡
	vec2 c = light_of(Curtain(70.0, 30.0, 5.0, 80.0, 40.0, 0.15, -120.0, 560.0, 110.0, 0.05, 0.75, 0.3), p, t + 90.0);
	float light = a.x + b.x + c.x;
	float high = (a.x * a.y + b.x * b.y * 1.15 + c.x * c.y * 0.6) / max(light, 0.001);
	// 地平線附近一整片微微的綠光
	float haze = smoothstep(30.0, 108.0, p.y) * 0.16;
	float dither = bayer(p) - 0.5;
	float step_light = clamp(floor(light * 9.0 + dither + 0.5) / 9.0, 0.0, 1.0);
	float step_high = floor(high * 7.0 + dither + 0.5) / 7.0;
	vec3 green = mix(vec3(0.05, 0.62, 0.36), vec3(0.16, 0.92, 0.50), smoothstep(0.15, 0.55, step_light));
	vec3 color = mix(green, vec3(0.74, 1.0, 0.82), smoothstep(0.7, 1.15, step_light));
	color = mix(color, vec3(0.16, 0.62, 0.62), smoothstep(0.35, 0.6, step_high));
	color = mix(color, vec3(0.46, 0.30, 0.68), smoothstep(0.55, 0.85, step_high));
	float step_haze = floor(haze * 24.0 + dither + 0.5) / 24.0;
	float alpha = max(min(step_light * 1.25, 0.95), step_haze);
	COLOR *= vec4(mix(vec3(0.10, 0.60, 0.42), color, step(0.001, step_light)), alpha);
}
