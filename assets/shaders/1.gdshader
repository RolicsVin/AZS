shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

// Цветокоррекция
uniform float saturation : hint_range(0.0, 2.0) = 0.68;
uniform float contrast : hint_range(0.5, 1.5) = 1.12;
uniform float brightness : hint_range(0.0, 2.0) = 0.94;

// Тёплый оттенок
uniform vec3 tint_color : source_color = vec3(1.0, 0.91, 0.78);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.22;

// Виньетка
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.48;
uniform float vignette_size : hint_range(0.1, 1.0) = 0.72;

// Плёночное зерно
uniform float grain_strength : hint_range(0.0, 0.2) = 0.065;
uniform float grain_speed : hint_range(0.0, 30.0) = 12.0;

// Общее затемнение
uniform float darkening : hint_range(0.0, 1.0) = 0.20;


float random_noise(vec2 uv) {
    return fract(
        sin(dot(uv, vec2(12.9898, 78.233)))
        * 43758.5453
    );
}

void fragment() {
    vec2 uv = SCREEN_UV;

    // Исходное изображение
    vec3 color = texture(screen_texture, uv).rgb;

    // Насыщенность
    float luminance = dot(color, vec3(0.299, 0.587, 0.114));
    color = mix(vec3(luminance), color, saturation);

    // Контраст и яркость
    color = (color - 0.5) * contrast + 0.5;
    color *= brightness;

    // Тёплая цветокоррекция
    color = mix(color, color * tint_color, tint_strength);

    // Виньетка
    vec2 centered_uv = uv - 0.5;
    centered_uv.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;

    float vignette_distance = length(centered_uv);
    float vignette = smoothstep(
        vignette_size * 0.55,
        vignette_size,
        vignette_distance
    );

    color *= 1.0 - vignette * vignette_strength;

    // Анимированное плёночное зерно
    vec2 noise_uv = floor(FRAGCOORD.xy);
    float frame = floor(TIME * grain_speed);

    float noise = random_noise(
        noise_uv + vec2(frame * 17.0, frame * 31.0)
    );

    color += (noise - 0.5) * grain_strength;

    // Общее затемнение
    color *= 1.0 - darkening;

    COLOR = vec4(color, 1.0);
}