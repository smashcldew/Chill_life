shader_type canvas_item;
// 把原尺寸的人物縮成小人：每一格看它蓋到的原圖像素，取佔最多的顏色，不會混色變糊。

// 縮小後的格數
uniform vec2 small_size;
// 一格是原圖的幾個像素，以及第一格從原圖的哪裡開始
uniform float step_size = 1.6666667;
uniform vec2 origin;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 from = origin + floor(UV * small_size) * step_size;
	ivec2 first = ivec2(floor(from));
	vec4 colors[9];
	float weights[9];
	for (int i = 0; i < 9; i++) {
		ivec2 at = first + ivec2(i % 3, i / 3);
		vec2 covered = clamp(min(from + step_size, vec2(at) + 1.0) - max(from, vec2(at)), 0.0, 1.0);
		colors[i] = texelFetch(TEXTURE, at, 0);
		colors[i].a = step(0.5, colors[i].a);
		weights[i] = covered.x * covered.y;
	}
	vec4 best = vec4(0.0);
	float most = 0.0;
	for (int i = 0; i < 9; i++) {
		float sum = 0.0;
		for (int j = 0; j < 9; j++) {
			vec4 away = abs(colors[i] - colors[j]);
			bool is_same = colors[i].a == colors[j].a && (colors[i].a < 0.5 || max(away.r, max(away.g, away.b)) < 0.002);
			sum += is_same ? weights[j] : 0.0;
		}
		if (sum > most + 0.001) {
			most = sum;
			best = colors[i];
		}
	}
	COLOR = best * tint;
}
