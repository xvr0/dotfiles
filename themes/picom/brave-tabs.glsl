#version 330
// Semitransparent tab bar for Brave: only pixels in the frame color, in the top
// strip of the window, so the tab texts, the active tab and the page stay solid.
// Rendered by ~/.scripts/themectl to brave-tabs.glsl (gitignored), which is used
// by window-shader-fg-rule in picom.conf.
in vec2 texcoord;
uniform sampler2D tex;
vec4 default_post_processing(vec4 c);

const vec3 frame = vec3({{bg_dim_rgb}}) / 255.0;    // "frame" in themes/brave/manifest.json
const float strip = float({{brave_tabs_height}});   // height of the tab bar in pixels
const float alpha = float({{opacity}});

vec4 window_shader() {
    vec4 c = texture2D(tex, texcoord / textureSize(tex, 0), 0);
    if (texcoord.y < strip) {
        // 0 = frame color, 1 = something else; smooth, for antialiased edges
        float other = smoothstep(0.01, 0.035, distance(c.rgb, frame));
        c *= mix(alpha, 1.0, other);    // premultiplied alpha
    }
    return default_post_processing(c);
}
