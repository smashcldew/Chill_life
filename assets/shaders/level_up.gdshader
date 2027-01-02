shader_type canvas_item;
// 升級時鋪滿畫面的光芒：從字的後面往四周散開，慢慢轉。一格一格的，和其他像素圖一致。

uniform vec2 screen = vec2(480.0, 320.0);
uniform vec2 center = vec2(240.0, 176.0);
// 0 = 看不見，1 = 最亮
uniform float power = 0.0;
uniform float turn = 0.0;

const float CELL = 2.0;
const float RAYS = 14.0;

void fragment() {
	vec2 cell = floor(UV * screen / CELL);
	vec2 away = (cell + 0.5) * CELL - center;
	float far = length(away) / 290.0;
	float ray = abs(fract(atan(away.y, away.x) / TAU * RAYS + turn) - 0.5) * 2.0;
	float light = smoothstep(0.42, 0.62, ray) * 0.30 + 0.12;
	light *= 1.0 - 0.55 * min(far, 1.0);
	// 分成幾階，中間用交錯的點過渡
	float checker = mod(cell.x + cell.y, 2.0) * 0.5;
	light = floor(light * 20.0 + checker) / 20.0;
	COLOR = vec4(mix(vec3(1.0, 0.95, 0.72), vec3(1.0, 0.78, 0.36), min(far, 1.0)), light * power);
}
