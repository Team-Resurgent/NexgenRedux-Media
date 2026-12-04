// Cloth: an entity made a sheet of points with cloth(), held by pins, falling, blown by Space::wind, and kept out of
// whatever has a collider and of the ground. A flag on a pole, a sheet dropped over a ball and a box, and a curtain
// that balls are thrown at: it gives as they hit it and slows them, and they push it back.

class ClothScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 26);
    Font@ big = Assets::font("engine:freesans.sfn", 54);
    Texture@ check = Assets::texture("shared:picture/cloth-check.png");
    Texture@ flagPicture = Assets::texture("shared:picture/cloth-flag.png");
    array<string> names = { "A flag", "A sheet, dropped", "A curtain" };
    array<string> notes = { "Pinned along one edge, in a gusting wind", "Pinned nowhere: it drapes over what is solid", "Pinned along the top; the balls push it, and it them" };
    uint scene = 0;
    float shownFor = 0, since = 0, turn = 0;
    array<Entity@> things;
    Entity@ cloth;

    void onEnter()
    {
        Mesh@ floor = Mesh();
        for (int z = -6; z < 6; z++)
            for (int x = -6; x < 6; x++)
            {
                float a = float(x) * 2, b = float(z) * 2;
                floor.quad(Vec3(a, 0, b + 2), Vec3(a + 2, 0, b + 2), Vec3(a + 2, 0, b), Vec3(a, 0, b), (x + z) % 2 == 0 ? Color(0.42f, 0.46f, 0.4f) : Color(0.36f, 0.4f, 0.35f));
            }
        Space::spawn(Vec3(0, 0, 0)).mesh(floor);
        Space::ground(0);
        Space::sky(Color(0.28f, 0.45f, 0.72f), Color(0.82f, 0.86f, 0.9f));
        Space::fog(Color(0.82f, 0.86f, 0.9f), 20, 50);
        Space::sun(Vec3(0.5f, 0.8f, 0.6f), Color(1.0f, 0.94f, 0.84f));
        Space::ambient(Color(0.45f, 0.5f, 0.6f), Color(0.2f, 0.2f, 0.18f));
        Space::shadows(0.6f, 16);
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

    void use(uint n)
    {
        for (uint i = 0; i < things.length(); i++)
            things[i].destroy();
        things.resize(0);
        scene = n;
        shownFor = since = 0;
        if (n == 0)
        {
            Space::wind = Vec3(1.8f, 0, 0.5f);
            thing(Vec3(0, 3, 0), SolidCylinder, Vec3(0.12f, 6, 0.12f), Color(0.85f, 0.85f, 0.8f)).cube(Vec3(1, 1, 1));
            @cloth = thing(Vec3(1.56f, 5.9f, 0), SolidBox, Vec3(1, 1, 1), White);
            cloth.cloth(24, 15, 3, 1.9f, "left", 0.2f);
            cloth.skin(flagPicture);
        }
        else if (n == 1)
        {
            Space::wind = Vec3(0.1f, 0, 0);
            Entity@ ball = thing(Vec3(0.4f, 0.6f, 0), SolidSphere, Vec3(1.2f, 1.2f, 1.2f), Color(0.9f, 0.5f, 0.2f));
            ball.sphere(0.5f);
            ball.wall = true;
            Entity@ box = thing(Vec3(-1, 0.4f, 0.3f), SolidBox, Vec3(0.8f, 0.8f, 0.8f), Color(0.3f, 0.5f, 0.8f));
            box.cube(Vec3(1, 1, 1));
            box.wall = true;
            drop();
        }
        else
        {
            Space::wind = Vec3(0, 0, -0.15f);
            thing(Vec3(0, 3.2f, 0), SolidBox, Vec3(4.4f, 0.08f, 0.08f), Color(0.5f, 0.35f, 0.2f));
            @cloth = thing(Vec3(0, 3.15f, 0), SolidBox, Vec3(1, 1, 1), White);
            cloth.cloth(30, 24, 4, 3, "top", 0.4f);
            cloth.skin(check);
        }
    }

    // The sheet, laid flat over the ball and the box and let go.
    void drop()
    {
        if (cloth !is null && scene == 1)
            cloth.destroy();
        @cloth = Space::spawn(Vec3(-0.2f, 2.6f, -1.6f));
        cloth.angles = Vec3(-90, 0, 0);
        cloth.shape(SolidBox, White);
        cloth.cloth(32, 32, 3.2f, 3.2f, "none", 0.3f);
        cloth.skin(check);
        things.insertLast(cloth);
    }

    void update(float dt)
    {
        shownFor += dt;
        since += dt;
        if (Input::pressed("right") || (shownFor > 5.5f && !Input::usingPad && !Input::hasMouse))
            use((scene + 1) % 3);
        else if (Input::pressed("left"))
            use((scene + 2) % 3);
        if (scene == 1 && since > 6)
        {
            since = 0;
            things.removeAt(things.findByRef(cloth));
            drop();
        }
        if (scene == 2 && since > 0.9f)
        {
            since = 0;
            Entity@ ball = thing(Vec3(random(-1.4f, 1.4f), 1.3f, 5), SolidSphere, Vec3(0.5f, 0.5f, 0.5f), hsv(random(0, 1), 0.6f, 1));
            ball.sphere(0.5f);
            ball.mass = 2;
            ball.gravity = 1;
            ball.bounce = 0.2f;
            ball.motion = Vec3(random(-0.5f, 0.5f), 2.5f, -9);
            ball.lifetime = 4;
        }
        turn += dt * 0.15f;
        Vec3 look = scene == 0 ? Vec3(1.5f, 4.6f, 0) : scene == 1 ? Vec3(0, 0.6f, 0) : Vec3(0, 1.6f, 0);
        float away = scene == 0 ? 7.5f : scene == 1 ? 5 : 7;
        float a = scene == 2 ? 0.5f + sin(turn) * 0.35f : turn;
        Space::camera(look + Vec3(sin(a) * away, scene == 1 ? 2.6f : 0.6f, cos(a) * away), look, 55);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        float a = clamp(shownFor * 3, 0, 1) * clamp((5.3f - shownFor) * 2 + 1, 0.35f, 1);
        c.text(big, names[scene], 60, 40, Color(1, 1, 1, a));
        c.text(font, notes[scene] + (Input::usingPad ? "" : ".   Left and right: another"), 62, 104, Color(0.95f, 0.97f, 1, 0.85f * a));
    }
}
