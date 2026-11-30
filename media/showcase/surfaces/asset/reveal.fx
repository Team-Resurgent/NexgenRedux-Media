// The bricks only where the trail has been: a drawing effect given a picture more, Effect::texture(1, trail), read
// here as extra1. Its uvs go to 3 across, the bricks repeated; the trail is read once across.
float4 shade(float4 tint, float2 uv)
{
    float4 bricks = picture(uv);
    float been = saturate(extra1(uv / 3.0).r * 1.6);
    return float4(lerp(bricks.rgb * 0.1, bricks.rgb, been), bricks.a) * tint;
}
