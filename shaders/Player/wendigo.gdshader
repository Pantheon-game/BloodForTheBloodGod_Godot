shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform float threshold : hint_range(0.0, 1.0) = 0.5;
uniform float softness : hint_range(0.0, 0.5) = 0.1;

uniform float noise_strength : hint_range(0.0, 1.0) = 0.1;
uniform float noise_scale : hint_range(1.0, 500.0) = 150.0;

// Changed default to pure black
uniform vec4 dark_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 light_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// Simple hash-based noise
float random(vec2 uv) {
    return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    vec3 screen_color = texture(screen_texture, SCREEN_UV).rgb;
    float luminance = dot(screen_color, vec3(0.299, 0.587, 0.114));

    // Generate screen-space noise
    float noise = random(SCREEN_UV * noise_scale);

    // Shift luminance by centered noise for the threshold logic
    float threshold_luminance = luminance + (noise - 0.5) * noise_strength;

    float edge0 = threshold - softness;
    float edge1 = threshold + softness;
    float factor = smoothstep(edge0, edge1, threshold_luminance);

    // NEW LOGIC: Multiply light_color by luminance to get "shades of red"
    // instead of a flat color.
    vec3 dynamic_red = light_color.rgb * luminance;

    ALBEDO = mix(dark_color.rgb, dynamic_red, factor);
}