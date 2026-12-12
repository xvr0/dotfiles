#version 330
in vec2 texcoord;
uniform sampler2D tex;
vec4 default_post_processing(vec4 c);

vec4 window_shader() {
    vec4 c = texelFetch(tex, ivec2(texcoord), 0);
    float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    
    vec3 dark_bg = vec3(0.157, 0.157, 0.157);  // #282828
    vec3 light_fg = vec3(0.922, 0.859, 0.698); // #ebdbb2
    
    // Invert: Bright pixels map to dark_bg, Dark pixels map to light_fg
    vec3 color = mix(light_fg, dark_bg, luma);
    
    return default_post_processing(vec4(color, c.a));
}
