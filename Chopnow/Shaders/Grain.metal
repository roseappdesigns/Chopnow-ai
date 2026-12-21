//
//  Grain.metal
//  Chopnow
//
//  Film grain for the brand backgrounds. Used through SwiftUI's colorEffect modifier.
//

#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

/// Adds fine, static luminance noise to each pixel.
/// - position: the pixel's position in the view, supplied by SwiftUI.
/// - color: the pixel's current colour (premultiplied alpha).
/// - intensity: the peak brightness change, e.g. 0.05 for a subtle grain.
[[ stitchable ]] half4 filmGrain(float2 position, half4 color, float intensity) {
    // Sample on a half-point grid so the grain stays fine on high-density displays.
    float2 cell = floor(position * 2.0);
    float noise = fract(sin(dot(cell, float2(12.9898, 78.233))) * 43758.5453);
    half shift = half((noise - 0.5) * intensity);
    return half4(color.rgb + shift * color.a, color.a);
}
