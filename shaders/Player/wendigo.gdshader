shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform float threshold : hint_range(0.0, 1.0) = 0.2;
uniform vec4 highlight_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    // Sample the actual screen color behind the quad
    vec3 screen_color = texture(screen_texture, SCREEN_UV).rgb;

    // Convert to luminance
    float luminance = dot(screen_color, vec3(0.299, 0.587, 0.114));

    // High-contrast threshold
    if (luminance > threshold) {
        ALBEDO = highlight_color.rgb;
    } else {
        ALBEDO = vec3(0.0);
    }
}