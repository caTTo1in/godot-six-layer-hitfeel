shader_type canvas_item;
render_mode unshaded;

// Layer 03: 100% Pure-White Hit Flash Shader
// Assign a unique ShaderMaterial per enemy instance and drive `flash_amount` from 1.0 -> 0.0.
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash_amount);
}
