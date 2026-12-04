// Jelly: entities made soft with softBody(), a skin of points held by springs and kept full, pulled back to their own
// shape as they turn. Four jellies from wobbly to firm with balls dropped on them, a pile of soft things in a tray,
// and a big jelly poked now and then beside a water balloon that keeps bouncing.

class JellyScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 26);
    Font@ big = Assets::font("engine:freesans.sfn", 54);
    array<string> names = { "Jellies", "A pile", "Poked" };
    array<string> notes = { "Stiffness 0.15, 0.35, 0.6 and 0.9: a ball dropped on each in turn", "Balls and boxes, soft, resting on one another",
                            "Poked with softPoke; a water balloon, pushed up now and then" };
    uint scene = 0;
    float shownFor = 0, since = 0, turn = 0, hop = 0;
    uint dropped = 0;
    array<Entity@> things;
    array<Entity@> softs;

    void onEnter()
    {
        Mesh@ floor = Mesh();
        for (int z = -6; z < 6; z++)
            for (int x = -6; x < 6; x++)
            {
                float a = float(x) * 2, b = float(z) * 2;
                floor.quad(Vec3(a, 0, b + 2), Vec3(a + 2, 0, b + 2), Vec3(a + 2, 0, b), Vec3(a, 0, b), (x + z) % 2 == 0 ? Color(0.46f, 0.44f, 0.5f) : Color(0.4f, 0.38f, 0.44f));
            }
        Space::spawn(Vec3(0, 0, 0)).mesh(floor);
        Space::ground(0);
        Space::sky(Color(0.16f, 0.2f, 0.36f), Color(0.5f, 0.45f, 0.56f));
        Space::fog(Color(0.5f, 0.45f, 0.56f), 18, 45);
        Space::sun(Vec3(0.4f, 0.85f, 0.5f), Color(1.0f, 0.95f, 0.88f));
        Space::ambient(Color(0.55f, 0.55f, 0.62f), Color(0.3f, 0.26f, 0.24f));
        Space::shadows(0.55f, 12);
        use(0);
    }

    Entity@ thing(const Vec3 &in at, Solid solid, const Vec3 &in size, const Color &in color)
    {
        Entity@ e = Space::spawn(at);
        e.shape(solid, color);
        e.size = size;
        things.insertLast(e);
        return e;
    }

    Entity@ soft(const Vec3 &in at, bool ball, const Vec3 &in size, const Color &in color, float stiffness, float pressure = 1, float mass = 1, uint detail = 6)
    {
        Entity@ e = Space::spawn(at);
        e.shape(ball ? SolidSphere : SolidBox, color);
        e.softBody(ball ? "ball" : "box", size, mass, stiffness, pressure, detail);
        e.shine = 0.8f;
        things.insertLast(e);
        softs.insertLast(e);
        return e;
    }

    void use(uint n)
    {
        for (uint i = 0; i < things.length(); i++)
            things[i].destroy();
        things.resize(0);
        softs.resize(0);
        scene = n;
        shownFor = since = 0;
        dropped = 0;
        if (n == 0)
        {
            array<Color> colors = { Color(0.95f, 0.2f, 0.25f), Color(1, 0.6f, 0.15f), Color(0.35f, 0.85f, 0.3f), Color(0.55f, 0.3f, 0.9f) };
            array<float> stiff = { 0.15f, 0.35f, 0.6f, 0.9f };
            for (uint i = 0; i < 4; i++)
                soft(Vec3(float(i) * 1.5f - 2.25f, 1.2f, 0), false, Vec3(1, 1, 1), colors[i], stiff[i], 1, 2, 7);
        }
        else if (n == 1)
        {
            Color wood = Color(0.55f, 0.38f, 0.24f);
            thing(Vec3(0, 0.4f, -1.6f), SolidBox, Vec3(3.4f, 0.8f, 0.2f), wood).cube(Vec3(1, 1, 1));
            thing(Vec3(0, 0.4f, 1.6f), SolidBox, Vec3(3.4f, 0.8f, 0.2f), wood).cube(Vec3(1, 1, 1));
            thing(Vec3(-1.6f, 0.4f, 0), SolidBox, Vec3(0.2f, 0.8f, 3.0f), wood).cube(Vec3(1, 1, 1));
            thing(Vec3(1.6f, 0.4f, 0), SolidBox, Vec3(0.2f, 0.8f, 3.0f), wood).cube(Vec3(1, 1, 1));
            for (uint i = 0; i < things.length(); i++)
                things[i].wall = true;
        }
        else
        {
            thing(Vec3(-0.6f, 0.1f, 0), SolidCylinder, Vec3(2.6f, 0.2f, 2.6f), Color(0.92f, 0.94f, 0.96f)).cube(Vec3(1, 1, 1));
            things[things.length() - 1].wall = true;
            soft(Vec3(-0.6f, 0.95f, 0), false, Vec3(1.5f, 1.4f, 1.5f), Color(0.3f, 0.75f, 0.95f), 0.2f, 1, 4, 10);
            soft(Vec3(1.8f, 1.5f, 0.3f), true, Vec3(0.9f, 0.9f, 0.9f), Color(0.95f, 0.45f, 0.7f), 0.06f, 1.1f, 1.5f, 8);
        }
    }

    void update(float dt)
    {
        shownFor += dt;
        since += dt;
        if (Input::pressed("right") || (shownFor > 9 && !Input::usingPad && !Input::hasMouse))
            use((scene + 1) % 3);
        else if (Input::pressed("left"))
            use((scene + 2) % 3);
        if (scene == 0 && since > 1.6f && shownFor > 1.5f)
        {
            since = 0;
            Entity@ ball = thing(Vec3(float(dropped % 4) * 1.5f - 2.25f, 3.2f, 0), SolidSphere, Vec3(0.45f, 0.45f, 0.45f), Color(0.25f, 0.25f, 0.28f));
            ball.sphere(0.5f);
            ball.mass = 3;
            ball.gravity = 1;
            ball.bounce = 0.1f;
            ball.lifetime = 5;
            ball.shine = 0.9f;
            dropped++;
        }
        if (scene == 1 && since > 0.7f && dropped < 14)
        {
            since = 0;
            bool ball = dropped % 3 != 1;
            float s = random(0.55f, 0.8f);
            soft(Vec3(random(-0.8f, 0.8f), 2.6f, random(-0.7f, 0.7f)), ball, ball ? Vec3(s, s, s) : Vec3(s, s * 0.8f, s), hsv(random(0, 1), 0.65f, 1), random(0.25f, 0.6f), 1, 1, 6);
            dropped++;
        }
        if (scene == 2 && softs.length() == 2)
        {
            if (since > 1.4f)
            {
                since = 0;
                Vec3 side = softs[0].place + Vec3(-0.2f, 0.3f, 0.75f);
                softs[0].softPoke(side, Vec3(0, 0, -9), 0.7f);
            }
            hop += dt;
            if (hop > 2.3f && softs[1].place.y < 0.6f)
            {
                hop = 0;
                softs[1].softPush(Vec3(random(-0.6f, 0.2f), 4.5f, random(-0.3f, 0.3f)));
            }
        }
        turn += dt * 0.15f;
        Vec3 look = scene == 0 ? Vec3(0, 0.7f, 0) : scene == 1 ? Vec3(0, 0.5f, 0) : Vec3(0.4f, 0.8f, 0);
        float away = scene == 0 ? 6.2f : scene == 1 ? 5.2f : 5.2f;
        float a = scene == 0 ? sin(turn) * 0.35f : turn;
        Space::camera(look + Vec3(sin(a) * away, 2.0f, cos(a) * away), look, 50);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        float a = clamp(shownFor * 3, 0, 1) * clamp((8.8f - shownFor) * 2 + 1, 0.35f, 1);
        c.text(big, names[scene], 60, 40, Color(1, 1, 1, a));
        c.text(font, notes[scene] + (Input::usingPad ? "" : ".   Left and right: another"), 62, 104, Color(1, 0.98f, 0.95f, 0.9f * a));
    }
}
