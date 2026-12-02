// Ray tracing out of doors, where the GPU can: hills of land, a tower of blocks and shapes drawn by marching along rays,
// with a robot and some stones among them, under a low sun. Every shadow's edge is as soft as the sun is wide, sharp
// where something touches what it falls on and softer the further it falls; corners, creases and where things stand are
// darker, as less of the sky reaches them. Up and Down make the sun wider or narrower, Left and Right turn that darkening
// off and on, and Accept turns the rays off and on.

class RayHillsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ big = Assets::font("engine:freesans.sfn", 34);
    Model@ robot = Assets::model("shared:model/robot.glb");
    array<float> suns = { 0.5f, 1.5f, 4, 8 };
    uint sun = 2;
    bool occlusion = true;
    float t = 0;

    void onEnter()
    {
        Space::sky(Color(0.25f, 0.42f, 0.75f), Color(0.95f, 0.78f, 0.6f));
        Space::sun(Vec3(-0.8f, 0.36f, 0.3f), Color(1.5f, 1.2f, 0.9f));
        Space::ambient(Color(0.3f, 0.36f, 0.48f), Color(0.16f, 0.14f, 0.1f));
        Space::shadows(1, 60);
        Space::hdr = true;
        Space::rayTracing = true;
        Space::rayReflections = true;
        Space::raySunSize = suns[sun];
        Space::rayOcclusion = 0.8f;

        // Hills, gentle near the middle.
        Space::land(7, 64, 1.5f, 6, 0.45f);

        // A tower of blocks: stone, with brick round its top, and a gap through it for the sun.
        float floor = Space::height(-3, -2);
        Space::voxels(Vec3(-5, floor - 1, -4), 8, 18, 8, 0.5f);
        for (int y = 0; y < 16; y++)
            for (int x = 1; x < 7; x++)
                for (int z = 1; z < 7; z++)
                {
                    bool wall = x == 1 || x == 6 || z == 1 || z == 6;
                    bool gap = y >= 6 && y < 9 && (x == 3 || x == 4);
                    if (wall && !gap)
                        Space::setVoxel(x, y, z, y >= 13 ? 7 : 3);
                }

        // A robot, and stones round it, standing where the land is.
        Entity@ r = Space::spawn(Vec3(1.5f, Space::height(1.5f, 1.2f), 1.2f));
        r.model(robot);
        r.animate("idle");
        r.orientation = Quat(Vec3(0, 1, 0), -40);
        for (int i = 0; i < 6; i++)
        {
            float a = float(i) * 1.05f + 0.3f;
            float x = 1.5f + cos(a) * 2.6f, z = 1.2f + sin(a) * 2.6f;
            Entity@ s = Space::spawn(Vec3(x, Space::height(x, z) + 0.25f, z));
            s.shape(i % 2 == 0 ? SolidSphere : SolidBox, Color(0.6f, 0.58f, 0.55f));
            s.size = Vec3(0.7f, 0.5f, 0.6f);
            s.orientation = Quat(Vec3(0, 1, 0), float(i) * 37);
        }
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
            Space::rayTracing = !Space::rayTracing;
        if (Input::pressed("up") && sun + 1 < suns.length())
            sun++;
        if (Input::pressed("down") && sun > 0)
            sun--;
        if (Input::pressed("left") || Input::pressed("right"))
            occlusion = !occlusion;
        Space::raySunSize = suns[sun];
        Space::rayOcclusion = occlusion ? 0.8f : 0;

        // Shapes melting together, floating over the hill beside the tower.
        float ground = Space::height(4.5f, -3);
        Space::clearField();
        Space::field(FieldSphere, Vec3(4.5f, ground + 1.6f + sin(t * 0.7f) * 0.3f, -3), Vec3(0.9f, 0, 0), Color(0.95f, 0.55f, 0.3f), 0.5f);
        Space::field(FieldTorus, Vec3(4.5f, ground + 1.1f, -3), Vec3(1.3f, 0.22f, 0), Color(0.3f, 0.6f, 0.95f), 0.3f, JoinAdd, t * 0.3f);
        Space::field(FieldCylinder, Vec3(4.5f, ground + 0.4f, -3), Vec3(0.3f, 0.6f, 0), Color(0.85f, 0.82f, 0.75f), 0.4f);
        Space::fieldLook(0.5f, 0.15f);

        float c = t * 0.04f + 0.35f;
        float h = Space::height(1, -1);
        Space::camera(Vec3(1 + sin(c) * 16, h + 6.5f, -1 + cos(c) * 16), Vec3(1, h + 1.2f, -1.5f));
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 1000, 136, 12, Color(0, 0, 0, 0.5f));
        string how;
        if (!Space::canTrace)
            how = "This GPU can't trace rays: shadow maps, as before. Rays need Vulkan, Direct3D 12 or Metal.";
        else if (Space::traced)
            how = "Traced: the sun " + formatFloat(suns[sun], "", 0, 1) + " degrees wide" + (occlusion ? ", corners darkened" : ", corners not darkened");
        else
            how = "Rasterised: shadow maps, as sharp near as far";
        c.text(big, "Traced Hills", 40, 30);
        c.text(font, how, 40, 76);
        string keys = Space::canTrace ? "Accept: rays " + (Space::rayTracing ? "off" : "on") + "    Up, down: the sun's width    Left, right: corners" : "Another GPU may: --gpu, or the gpu setting";
        c.text(font, keys + "    " + App::gpu + "  " + formatInt(int(App::fps + 0.5f)) + " fps", 40, 112);
    }
}
