shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float outline_width : hint_range(0.0, 10.0) = 1.5;

void fragment() {
    vec4 col = texture(TEXTURE, UV);
    vec2 size = outline_width / vec2(textureSize(TEXTURE, 0));
    
    float alpha = texture(TEXTURE, UV + vec2(size.x, 0.0)).a
                + texture(TEXTURE, UV - vec2(size.x, 0.0)).a
                + texture(TEXTURE, UV + vec2(0.0, size.y)).a
                + texture(TEXTURE, UV - vec2(0.0, size.y)).a;
    
    if (col.a > 0.5) {
        COLOR = col;
    } else if (alpha > 0.0) {
        COLOR = outline_color;
    } else {
        COLOR = vec4(0.0);
    }
}