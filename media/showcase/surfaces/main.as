// Pictures as surfaces: one drawn on and kept, a comet's trail fading in it; read back to see how much of it has been
// painted; given to an effect that shows bricks only where the trail has been; and pictures repeated, mirrored or
// clamped past their edges.

class SurfacesScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ small = Assets::font("engine:freesans.sfn", 18);
    Texture@ trail = Assets::picture(320, 180);
    Texture@ bricks = Assets::texture("shared:picture/bricks.png");
    Texture@ robot = Assets::texture("shared:picture/avatar.png");
    Texture@ planks = Assets::texture("shared:picture/planks.png");
    Effect@ reveal = Assets::effect("asset:reveal.fx");
    float t = 0;
    int frames = 0;
    string painted = "";

    void onEnter()
    {
        // How each is read past its edges: again and again, turned over each time, or its edge pixels on and on.
        bricks.wrap = WrapRepeat;
        robot.wrap = WrapMirror;
        planks.wrap = WrapClamp;
        reveal.texture(1, trail);
    }

    void update(float dt)
    {
        t += dt;
    }

    // A picture as a quad from (x, y), so big, its uvs from `from` to `to`.
    void quad(Canvas@ c, Texture@ picture, float x, float y, float w, float h, float from, float to)
    {
        array<Vec2> points = { Vec2(x, y), Vec2(x + w, y), Vec2(x + w, y + h), Vec2(x, y + h) };
        array<Vec2> uvs = { Vec2(from, from), Vec2(to, from), Vec2(to, to), Vec2(from, to) };
        c.mesh(picture, points, uvs);
    }

    void draw(Canvas@ c)
    {
        frames++;
        // The trail: drawn over what the picture had, a little darker each time, the comet where it is now.
        if (c.drawOnPicture(trail))
        {
            c.rect(0, 0, 320, 180, Color(0, 0, 0, 0.025f));
            float x = 160 + 135 * sin(t * 1.3f), y = 90 + 72 * sin(t * 1.9f + 0.6f);
            c.circle(x, y, 7, hsv(wrap(t * 0.08f, 0, 1), 0.55f, 1));
            c.endPicture();
        }
        // How much of it is painted, now and then: its pixels read back.
        if (frames % 30 == 1)
        {
            Pixels@ p = Assets::readPicture(trail);
            if (p is null)
            {
                painted = "Read back: not on this GPU";
            }
            else
            {
                int lit = 0, all = 0;
                for (uint py = 0; py < p.height; py += 4)
                {
                    for (uint px = 0; px < p.width; px += 4)
                    {
                        Color k = p.get(px, py);
                        if (k.r + k.g + k.b > 0.3f) lit++;
                        all++;
                    }
                }
                painted = "Read back: " + (lit * 100 / (all > 0 ? all : 1)) + "% painted";
            }
        }

        c.design(1280, 720);
        c.rect(0, 0, 1280, 720, Color(0.09f, 0.1f, 0.14f));
        c.text(font, "Kept: drawn on each frame, over what it had", 40, 36);
        c.image(trail, 40, 70, 580, 326);
        c.text(small, painted, 40, 406);

        bool shown = c.useEffect(reveal);
        quad(c, bricks, 660, 70, 580, 326, 0, 3);
        c.useEffect(null);
        c.text(font, "Given to an effect: bricks where the trail has been", 660, 36);
        if (!shown) c.text(small, "Effects aren't on this GPU: the bricks are drawn plainly", 660, 406);

        // The picture once across the middle, swaying, and what is past its edges either side.
        float along = 0.35f * sin(t * 0.7f);
        array<string> names = { "Repeated", "Mirrored", "Clamped" };
        array<Texture@> pictures = { bricks, robot, planks };
        for (uint i = 0; i < 3; i++)
        {
            float x = 40 + i * 410;
            c.text(font, names[i], x, 456);
            quad(c, pictures[i], x, 490, 380, 200, along - 0.9f, along + 1.9f);
        }
    }
}
