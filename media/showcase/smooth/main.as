// Smoothing edges: a yard of thin things, wire fences, a lattice tower, railings, that crawl and shimmer as the camera
// moves past them. Accept goes through the ways: none, FXAA, over time (TAA), and over time with the camera's motion
// blurred. The player's own choice is put back on the way out.

class SmoothScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ robot = Assets::model("shared:model/robot.glb");
    array<Entity@> walkers;
    Antialias before;
    int mode = 2;
    float t = 0, turn = 0;
    Entity@ runner;

    void onEnter()
    {
        before = Window::antialias;
        Space::sky(Color(0.35f, 0.55f, 0.85f), Color(0.85f, 0.88f, 0.92f));
        Space::sun(Vec3(-0.5f, 0.7f, 0.35f), Color(1.8f, 1.7f, 1.5f));
        Space::ambient(Color(0.22f, 0.25f, 0.3f), Color(0.12f, 0.11f, 0.1f));
        Space::shadows(1, 40);

        Mesh@ yard = Mesh();
        yard.plane(80, 80, 40, Color(0.46f, 0.44f, 0.4f));
        // Painted lines on the ground, a metre apart.
        for (int i = -20; i <= 20; i++)
        {
            yard.box(Vec3(float(i) * 2, 0.005f, 0), Vec3(0.04f, 0.01f, 80), Color(0.85f, 0.85f, 0.8f));
            yard.box(Vec3(0, 0.005f, float(i) * 2), Vec3(80, 0.01f, 0.04f), Color(0.85f, 0.85f, 0.8f));
        }
        // A wire fence round three sides: posts, and wires between them.
        Color metal(0.55f, 0.57f, 0.6f);
        for (int side = 0; side < 3; side++)
        {
            for (int i = 0; i <= 30; i++)
            {
                float a = -15 + float(i);
                Vec3 at = side == 0 ? Vec3(a, 1, -15) : side == 1 ? Vec3(-15, 1, a) : Vec3(15, 1, a);
                yard.box(at, Vec3(0.06f, 2, 0.06f), metal);
            }
            for (int w = 0; w < 9; w++)
            {
                float y = 0.15f + float(w) * 0.22f;
                if (side == 0)
                    yard.box(Vec3(0, y, -15), Vec3(30, 0.015f, 0.015f), metal);
                else
                    yard.box(Vec3(side == 1 ? -15 : 15, y, 0), Vec3(0.015f, 0.015f, 30), metal);
            }
        }
        // A lattice tower: four legs, rungs and crossed braces.
        for (int level = 0; level < 12; level++)
        {
            float y = float(level) * 1.2f;
            for (int c = 0; c < 4; c++)
            {
                float x = c == 0 || c == 3 ? -1 : 1, z = c < 2 ? -1 : 1;
                yard.box(Vec3(x, y + 0.6f, z), Vec3(0.08f, 1.2f, 0.08f), Color(0.7f, 0.25f, 0.2f));
            }
            yard.box(Vec3(0, y, -1), Vec3(2, 0.04f, 0.04f), Color(0.7f, 0.25f, 0.2f));
            yard.box(Vec3(0, y, 1), Vec3(2, 0.04f, 0.04f), Color(0.7f, 0.25f, 0.2f));
            yard.box(Vec3(-1, y, 0), Vec3(0.04f, 0.04f, 2), Color(0.7f, 0.25f, 0.2f));
            yard.box(Vec3(1, y, 0), Vec3(0.04f, 0.04f, 2), Color(0.7f, 0.25f, 0.2f));
        }
        Entity@ ground = Space::spawn(Vec3());
        ground.mesh(yard);
        // Its braces, crossed on two sides.
        for (int level = 0; level < 12; level++)
        {
            for (int k = 0; k < 4; k++)
            {
                Entity@ b = Space::spawn(Vec3(0, float(level) * 1.2f + 0.6f, k < 2 ? -1 : 1));
                b.shape(SolidBox, Color(0.7f, 0.25f, 0.2f));
                b.size = Vec3(2.6f, 0.03f, 0.03f);
                b.angles = Vec3(0, 0, k % 2 == 0 ? 31 : -31);
            }
        }
        // Railed steps.
        for (int i = 0; i < 10; i++)
        {
            Entity@ s = Space::spawn(Vec3(-6, 0.15f + float(i) * 0.3f, 2 - float(i) * 0.4f));
            s.shape(SolidBox, Color(0.75f, 0.72f, 0.66f));
            s.size = Vec3(2, 0.3f, 0.4f);
        }
        for (int r = 0; r < 2; r++)
        {
            Entity@ rail = Space::spawn(Vec3(-7 + float(r) * 2, 2.4f, 0.2f));
            rail.shape(SolidBox, metal);
            rail.size = Vec3(0.04f, 0.04f, 5.2f);
            rail.angles = Vec3(33.7f, 0, 0);
        }
        for (int i = 0; i < 4; i++)
        {
            Entity@ r = Space::spawn(Vec3(-3 + float(i) * 2, 0, 4));
            r.model(robot);
            r.animate("walk");
            walkers.insertLast(r);
        }
        // Something quick, to see it blurred by its own motion.
        @runner = Space::spawn(Vec3(0, 0.6f, 9));
        runner.shape(SolidSphere, Color(0.95f, 0.35f, 0.2f));
        runner.size = Vec3(1.2f, 1.2f, 1.2f);
        show();
    }

    void onExit()
    {
        Window::antialias = before;
    }

    void show()
    {
        Window::antialias = mode == 0 ? AntialiasOff : mode == 1 ? AntialiasFxaa : AntialiasTaa;
        Space::motionBlur = mode >= 3 ? 1.0f : 0.0f;
        Space::objectMotion = mode != 3;
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
        {
            mode = (mode + 1) % 5;
            show();
        }
        for (uint i = 0; i < walkers.length(); i++)
        {
            float a = t * 0.3f + float(i) * 1.57f;
            walkers[i].place = Vec3(cos(a) * 7, 0, sin(a) * 7);
            walkers[i].angles = Vec3(0, -a * 57.3f, 0);
        }
        float b = t * 1.6f;
        runner.place = Vec3(sin(b) * 9, 0.6f, cos(b) * 9);
        runner.angles = Vec3(b * 57.3f * 7.5f, b * 57.3f, 0);
        // A slow turn round the yard; quicker with motion blur, to see it; still, when what blurs is what moves.
        if (mode != 4)
            turn += dt * (mode == 3 ? 0.6f : 0.12f);
        float c = turn;
        Space::camera(Vec3(sin(c) * 11, 2.2f, cos(c) * 11), Vec3(0, 2.5f, 0), 60);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        array<string> names = { "None: edges crawl and wires break up", "FXAA: a pass over the finished picture",
                                "Over time (TAA): each frame nudged, last frame taken in", "Over time, with motion blur as the camera turns",
                                "Motion blur on what moves by itself: objectMotion" };
        c.roundRect(20, 20, 860, 96, 12, Color(0, 0, 0, 0.45f));
        c.text(font, names[mode], 40, 32);
        c.text(font, "Accept: next way", 40, 72);
    }
}
