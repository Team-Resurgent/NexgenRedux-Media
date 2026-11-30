// A sheen that sweeps across what is drawn through it: a drawing effect, for Canvas::useEffect. values[0].x is how bright.
float4 shade(float4 tint, float2 uv)
{
    float4 color = picture(uv) * tint;
    float sweep = frac((place.x + place.y * 0.5) / size.x * 0.8 - time * 0.25);
    float band = saturate(1.0 - abs(sweep - 0.5) * 6.0);
    return float4(color.rgb + band * values[0].x, color.a);
}
