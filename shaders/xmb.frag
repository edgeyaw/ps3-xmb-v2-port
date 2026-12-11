#version 440
// Port of the "PS3 XMB V2" Wallpaper Engine scene (Steam Workshop 2538713679) for personal use.
// Background: bkg_ps3_gradient.frag (monthly PS3 day/night colour strips). Wave: wavegfxv3.frag.
// Wave and particles are added on top of the background, as in the original scene (additive blending).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;       // seconds
    float freqC;      // wave freq (0.1)
    float freqT;      // twist freq (0.236)
    float month;      // 1-12
    float night;      // 0 = day, 1 = night
    float texelY;     // 1 / height
    vec4 tint;        // wave colour
    float sparkleGain; // particle "overbright" values from the original materials
    float bokehGain;
    vec2 texel;        // 1 / size in pixels
    float blurPx;      // post blur radius in pixels
    float waveMid;     // resting height of the wave (0 = top, 1 = bottom)
    float waveAmp;     // scale of its up/down swing (1 = Wallpaper Engine original)
    float waveThick;   // scale of its thickness (1 = Wallpaper Engine original)
};
layout(binding = 1) uniform sampler2D dayTex;
layout(binding = 2) uniform sampler2D nightTex;
layout(binding = 3) uniform sampler2D sparkleTex;  // particle layers (premultiplied), added on top
layout(binding = 4) uniform sampler2D bokehTex;

#define PI 3.14159265359
#define PI_INV 0.318309886

float waveCenter(float x) {
    x = 1.0 - x;
    float y = 0.0;
    y += 0.15 * cos(x * 2.2 - time * freqC);
    y += 0.02 * cos(x * 2.2 + time * freqC);
    y += 0.07 * cos(2.5 * (x * 2.2 + time * freqC));
    y += 0.01 * cos(2.5 * (x * 2.2 - time * freqC));
    return waveMid + y * waveAmp;
}

float waveDensity(float x, float theta) {
    float a = 2.5 * theta - 0.9425 * PI_INV * (freqT * time - 16.778 * x);
    float b = 3.5 * theta - 0.6283 * PI_INV * (freqT * time - 13.167 * x);
    return -0.00047 * (sin(a) * cos(b) + cos(a) * sin(b)) -
            0.000422 * (sin(theta - freqT * time + PI_INV * 4.5708 * x)) *
            (cos(freqT * time - 28.16 * PI_INV * x) + 3.545);
}

// The original runs the sparkle layer through "smooth_threshold" (Threshold 0.46, transition 6,
// Power 4.65, Boost 1.13) and then a light bokeh blur before it reaches the screen.
vec3 sparkleAt(vec2 p) {
    vec3 c = texture(sparkleTex, p).rgb * sparkleGain;
    float b = dot(c, vec3(0.2126, 0.7152, 0.0722));
    float m = pow(clamp((b - 0.46) * 6.0, 0.0, 1.0), 4.65);
    return c * m * 1.13;
}

vec3 sparkleBlurred(vec2 p) {
    // two rings of taps: a cheap stand-in for the original's bokeh blur
    vec3 sum = sparkleAt(p) * 2.0;
    float w = 2.0;
    for (int i = 0; i < 8; i++) {
        float a = float(i) * 0.785398;
        vec2 d = vec2(cos(a), sin(a)) * blurPx * texel;
        sum += sparkleAt(p + d * 0.5) * 1.5 + sparkleAt(p + d + vec2(-d.y, d.x) * 0.38);
        w += 2.5;
    }
    return sum / w * 1.6;
}

void main() {
    vec2 uv = qt_TexCoord0;

    // background
    float xstart = (month - 1.0 + 0.015625) / 12.0;
    vec2 buv = vec2(uv.x / 12.375 + xstart, uv.y);
    vec3 bg = mix(texture(dayTex, buv).rgb, texture(nightTex, buv).rgb, night);

    // wave
    float brightness = 0.0;
    float y_adj = uv.y - waveCenter(uv.x);
    float radius = (0.27 * cos(uv.x * 3.0 - time * freqT) + 0.1 * cos(uv.x * 2.0 - time * freqT * 0.75) + 0.75) * 0.10 * waveThick;
    float y_abs = abs(y_adj);
    if (y_abs <= radius) {
        float theta = asin(clamp(y_adj / radius, -1.0, 1.0));
        float side1 = abs(waveDensity(uv.x, theta)) + 0.0005;
        float side2 = abs(waveDensity(uv.x, PI - theta));
        brightness = side1 * 100.0 + side2 * 80.0;
        brightness = clamp(brightness * brightness * 2.9, 0.0, 1.0);
        if (y_abs > radius - texelY)
            brightness *= (radius - y_abs) / texelY;
    }

    vec3 c = bg + brightness * tint.rgb;
    c += sparkleBlurred(uv) + texture(bokehTex, uv).rgb * bokehGain;
    c = clamp(c, 0.0, 1.0);
    fragColor = vec4(c, 1.0) * qt_Opacity;
}
