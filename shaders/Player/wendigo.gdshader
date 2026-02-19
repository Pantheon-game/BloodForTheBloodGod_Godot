shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

// The center point of the transition
uniform float threshold : hint_range(0.0, 1.0) = 0.5;
// How "fuzzy" or soft the transition is. Higher = softer.
uniform float softness : hint_range(0.0, 0.5) = 0.1;

uniform vec4 dark_color : source_color = vec4(0.05, 0.0, 0.0, 1.0); // Very dark red/black
uniform vec4 light_color : source_color = vec4(1.0, 0.0, 0.0, 1.0); // Bright red

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    vec3 screen_color = texture(screen_texture, SCREEN_UV).rgb;
    float luminance = dot(screen_color, vec3(0.299, 0.587, 0.114));

    // smoothstep creates a smooth ramp between two values.
    // We create a window around the threshold based on softness.
    float edge0 = threshold - softness;
    float edge1 = threshold + softness;
    float factor = smoothstep(edge0, edge1, luminance);

    // Mix between our two colors based on the smooth factor
    ALBEDO = mix(dark_color.rgb, light_color.rgb, factor);
}