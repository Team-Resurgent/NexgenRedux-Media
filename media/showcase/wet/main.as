// Wet street: screen-space reflections with Space::reflections, the sky where what would be reflected isn't on the
// screen, and Space::puddles, which makes what faces up damp and darker with puddles lying over it that reflect as
// mirrors, rain rippling them. Accept goes through dry, reflecting, the sky, puddles and rain.

class WetScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 26);
    Font@ big = Assets::font("engine:freesans.sfn", 54);
    Texture@ cobbles = Assets::texture("shared:picture/cobbles.png");
    array<string> names = { "Dry", "Reflections", "And the sky", "Puddles", "Rain" };
    array<string> notes = { "Space::reflections(0)", "Space::reflections(0.8): only what is on the screen",
                            "Space::reflections(0.8, 1): the sky where nothing is found", "Space::puddles(0.45, 2.5): damp, and puddles as mirrors",
                            "Space::puddles(0.45, 2.5, 1): drops falling on them" };
    uint mode = 0;
    float shownFor = 0, along = 0;
    Entity@ ball;

    void onEnter()
    {
        Space::sky(Color(0.08f, 0.1f, 0.22f), Color(0.55f, 0.38f, 0.42f));
        Space::fog(Color(0.3f, 0.24f, 0.3f), 20, 60);
        Space::sun(Vec3(-0.3f, 0.25f, -0.9f), Color(0.5f, 0.42f, 0.5f));
        Space::ambient(Color(0.22f, 0.24f, 0.34f), Color(0.1f, 0.09f, 0.1f));
        Space::shadows(0.4f, 30);

        Mesh@ road = Mesh();
        for (int z = -40; z < 40; z += 2)
            for (int x = -6; x < 6; x += 2)
            {
                uint a = road.vertex(Vec3(x, 0, z + 2), Vec3(0, 1, 0), White, x / 4.0f, (z + 2) / 4.0f);
                uint b = road.vertex(Vec3(x + 2, 0, z + 2), Vec3(0, 1, 0), White, (x + 2) / 4.0f, (z + 2) / 4.0f);
                uint c = road.vertex(Vec3(x + 2, 0, z), Vec3(0, 1, 0), White, (x + 2) / 4.0f, z / 4.0f);
                uint d = road.vertex(Vec3(x, 0, z), Vec3(0, 1, 0), White, x / 4.0f, z / 4.0f);
                road.triangle(a, b, c);
                road.triangle(a, c, d);
            }
        Entity@ street = Space::spawn(Vec3());
        street.mesh(road);
        street.skin(cobbles, true);
        street.material(0, 0.8f);

        // Houses either side, their windows lit, and lamps along the way.
        Mesh@ houses = Mesh();
        for (int side = -1; side <= 1; side += 2)
            for (int i = 0; i < 8; i++)
            {
                float z = -36 + float(i) * 10;
                float h = 6 + float((i * 7 + side * 3 + 11) % 4) * 1.5f;
                houses.box(Vec3(side * 8.5f, h * 0.5f, z), Vec3(5, h, 9.6f), hsv(0.06f + float(i % 3) * 0.03f, 0.25f, 0.45f + float(i % 2) * 0.1f));
                for (int w = 0; w < 3; w++)
                    for (int f = 0; f < int(h / 3); f++)
                    {
                        Entity@ glass = Space::spawn(Vec3(side * 5.98f, 1.8f + float(f) * 3, z - 3 + float(w) * 3));
                        glass.shape(SolidBox, (i + w + f) % 3 == 0 ? Color(1, 0.75f, 0.4f) : Color(0.15f, 0.17f, 0.22f));
                        glass.size = Vec3(0.05f, 1.4f, 1.1f);
                        glass.glowing = (i + w + f) % 3 == 0 ? 1.0f : 0.0f;
                    }
            }
        Space::spawn(Vec3()).mesh(houses);
        array<Color> signs = { Color(1, 0.2f, 0.5f), Color(0.2f, 0.9f, 1), Color(0.5f, 1, 0.3f) };
        for (int i = 0; i < 6; i++)
        {
            float side = i % 2 == 0 ? -1 : 1;
            float z = -30 + float(i) * 11;
            Entity@ post = Space::spawn(Vec3(side * 5.3f, 2, z));
            post.shape(SolidCylinder, Color(0.12f, 0.12f, 0.14f));
            post.size = Vec3(0.12f, 4, 0.12f);
            Entity@ lamp = Space::spawn(Vec3(side * 5.0f, 4.1f, z));
            lamp.shape(SolidSphere, Color(1, 0.85f, 0.6f));
            lamp.size = Vec3(0.4f, 0.4f, 0.4f);
            lamp.glowing = 1;
            lamp.light(Color(1, 0.75f, 0.45f), 12);
            Entity@ sign = Space::spawn(Vec3(-side * 5.9f, 3.2f, z + 4));
            sign.shape(SolidBox, signs[i % 3]);
            sign.size = Vec3(0.15f, 0.6f, 2.4f);
            sign.glowing = 1;
        }
        @ball = Space::spawn(Vec3(1.5f, 0.5f, 0));
        ball.shape(SolidSphere, Color(0.9f, 0.3f, 0.2f));
        ball.size = Vec3(1, 1, 1);
        ball.material(0.2f, 0.3f);
        use(mode);
    }

    void use(uint m)
    {
        mode = m;
        shownFor = 0;
        Space::reflections(m == 0 ? 0.0f : 0.8f, m >= 2 ? 1.0f : 0.0f);
        Space::puddles(m >= 3 ? 0.45f : 0.0f, 2.5f, m >= 4 ? 1.0f : 0.0f);
    }

    void update(float dt)
    {
        shownFor += dt;
        if (Input::pressed("accept") || (shownFor > 4 && !Input::usingPad && !Input::hasMouse))
            use((mode + 1) % 5);
        along += dt;
        ball.place = Vec3(1.5f + sin(along * 0.7f) * 2, 0.5f, -4 - (along * 1.2f) % 30);
        ball.orientation = Quat(Vec3(1, 0, 0), -along * 80);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        float z = 6 - (along * 1.2f) % 30;
        Space::camera(Vec3(-1.5f, 1.7f, z), Vec3(0.5f, 0.6f, z - 8), 62);
        Space::draw(c);
        float a = clamp(shownFor * 3, 0, 1);
        c.text(big, names[mode], 60, 40, Color(1, 1, 1, a));
        c.text(font, notes[mode] + (Input::usingPad ? "" : ".   Accept: another"), 62, 104, Color(0.95f, 0.97f, 1, 0.85f * a));
        if (!Space::depthEffects)
            c.text(font, "This GPU can't see depth: no reflections here", 62, 660, Color(1, 0.8f, 0.6f));
    }
}
