shader_type canvas_item;
// 只作用于 3D 战场：把屏幕纹理按低分辨率网格取样，HUD 在其上层保持清晰。
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float pixel_size = 2.0;

void fragment() {
	vec2 screen_pixels = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 grid = max(screen_pixels / max(pixel_size, 1.0), vec2(1.0));
	vec2 uv = floor(SCREEN_UV * grid) / grid;
	COLOR = texture(screen_texture, uv);
}
