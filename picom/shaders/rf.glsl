#version 330
in vec2 texcoord;
uniform sampler2D tex;
vec4 default_post_processing(vec4 c);

vec4 window_shader() {
    vec4 c = texelFetch(tex, ivec2(texcoord), 0);
    
    float green_percentage = 0.8;
    float blue_percentage = 0.5; 
    
    vec3 color = vec3(c.r, c.g * green_percentage, c.b * blue_percentage);
    
    return default_post_processing(vec4(color, c.a));
}
