shader_type canvas_item;
render_mode blend_premul_alpha;

// The transparent 3D viewport already stores premultiplied color.
void fragment() {
	COLOR = texture(TEXTURE, UV);
}
