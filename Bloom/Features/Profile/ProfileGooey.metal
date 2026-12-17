#include <metal_stdlib>
using namespace metal;

static float profileSmoothMin(float a, float b, float k) {
    if (k <= 0.0f) {
        return min(a, b);
    }
    float h = clamp(0.5f + 0.5f * (b - a) / k, 0.0f, 1.0f);
    return mix(b, a, h) - k * h * (1.0f - h);
}

static float profileRoundedBox(float2 p, float2 halfSize, float radius) {
    float2 d = abs(p) - halfSize + float2(radius);
    return min(max(d.x, d.y), 0.0f) + length(max(d, 0.0f)) - radius;
}

/// The black drop: the cutout and the ball merged into one silhouette, minus the rectangular cutout.
/// The bridge is the smooth minimum of the two, so the neck stays a liquid connection.
[[ stitchable ]] half4 profileGooey(
    float2 position,
    half4 color,
    float2 avatarCenter,
    float avatarRadius,
    float2 islandCenter,
    float2 islandHalfSize,
    float gooeyness,
    float edgeSoftness
) {
    /// The cutout and the black rectangle share the same center and size, so changing the mask
    /// changes the rectangle too.
    float dAvatar = length(position - avatarCenter) - avatarRadius;
    float dIsland = profileRoundedBox(position - islandCenter, islandHalfSize, 0.0f);
    float merged = profileSmoothMin(dAvatar, dIsland, gooeyness);
    float alpha = 1.0f - smoothstep(-edgeSoftness, edgeSoftness, merged);

    return half4(0.0h, 0.0h, 0.0h, half(clamp(alpha, 0.0f, 1.0f)));
}
