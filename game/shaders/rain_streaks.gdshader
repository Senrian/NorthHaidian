shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

// Each stratum wraps independently around the camera. In world space the
// drops keep falling through the same columns when the rider moves.
uniform vec3 extent;
uniform vec4 band;
uniform float storm_clock;
uniform float density;
uniform float pixel_span;
uniform vec3 movement;
uniform vec3 wind_shift;
uniform vec3 tint : source_color = vec3(.78,.85,.89);
uniform float exposure;
uniform sampler2D roof_height : filter_nearest, repeat_disable;
uniform vec2 roof_origin;
varying float opacity;

void vertex() {
    float seed = INSTANCE_CUSTOM.w;
    vec3 velocity = vec3(.72 + seed * .47, -6.3 - seed * 4.1, -.61 + seed * .31);
    vec3 position = INSTANCE_CUSTOM.xyz + (velocity * storm_clock + wind_shift - CAMERA_POSITION_WORLD) / extent;
    vec3 rel = (fract(position + .5) - .5) * extent;
    float dist = length(rel);
    vec3 pos = mat3(VIEW_MATRIX) * rel;
    vec3 trail = mat3(VIEW_MATRIX) * (velocity - movement) * .014;
    vec2 side = normalize(vec2(trail.y, -trail.x) + vec2(.00001, .0));
    float blur = 1. - smoothstep(.62, 2.75, dist);
    float width = max(-pos.z * pixel_span * 1.65, .0042 + .023 * blur);
    VERTEX = pos + trail * (UV.y - .5) + vec3(side * width * (UV.x - .5), 0.);
    float fade = smoothstep(band.x,band.y,dist) * (1. - smoothstep(band.z,band.w,dist));
    float indoors = mix(.12 * smoothstep(5., 12., dist), 1., exposure);
    vec3 absolute = rel + CAMERA_POSITION_WORLD;
    float cover = textureLod(roof_height, (absolute.xz - roof_origin) / 96., 0.).r;
    float outside = smoothstep(cover, cover + .16, absolute.y);
    opacity = outside * fade * density * indoors * (.13 + seed * seed * .27) * (1. - .52 * blur) /
              ((1. + dist * .067) * (1. + length(movement) * .024));
}

void fragment() {
    float across = 1. - smoothstep(.03,.5,abs(UV.x - .5));
    float along = smoothstep(.0,.49,UV.y) * (1. - smoothstep(.77,1.,UV.y));
    ALBEDO = tint;
    ALPHA = opacity * across * along;
}
