// Haze: air that light shows in. By day a barn, dusty, the sun coming in through the gaps between its boards and the
// holes in its roof in shafts; at night, with Accept, a stage in smoke, spotlights sweeping it in cones, the middle one's
// with the dancers' shadows in it, and lanterns glowing round the edge. Where the GPU can't, the haze is fog.

class HazeScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ robot = Assets::model("shared:model/robot.glb");
    array<Entity@> barn, stage, spots;
    bool night = false;
    float t = 0;

    void onEnter()
    {
        Color wood(0.42f, 0.3f, 0.2f), dark(0.3f, 0.21f, 0.14f);
        // The barn: 16 across, 12 deep, 6 high. Its east wall, toward the sun, boards with gaps between; a roof with
        // boards missing.
        Mesh@ walls = Mesh();
        walls.box(Vec3(0, -0.05f, 0), Vec3(16, 0.1f, 12), Color(0.5f, 0.42f, 0.32f));
        for (int i = 0; i < 30; i++)
        {
            float z = -6 + 0.2f + float(i) * 0.4f;
            walls.box(Vec3(8, 3, z), Vec3(0.12f, 6, i % 4 == 1 ? 0.2f : 0.3f), i % 3 == 0 ? dark : wood);
        }
        walls.box(Vec3(-8, 3, 0), Vec3(0.12f, 6, 12), wood);
        walls.box(Vec3(0, 3, -6), Vec3(16, 6, 0.12f), wood);
        walls.box(Vec3(0, 3, 6), Vec3(16, 6, 0.12f), wood);
        for (int i = 0; i < 26; i++)
        {
            if (i == 7 || i == 8 || i == 15 || i == 19)
                continue;   // holes in the roof
            float x = -8 + 0.3f + float(i) * 0.6f;
            walls.box(Vec3(x, 6.05f, 0), Vec3(0.56f, 0.1f, 12.2f), dark);
        }
        Entity@ shell = Space::spawn(Vec3());
        shell.mesh(walls);
        barn.insertLast(shell);
        array<Vec3> crates = { Vec3(-4, 0.5f, -3), Vec3(-3, 0.5f, -3.4f), Vec3(-3.5f, 1.5f, -3.2f), Vec3(2, 0.5f, 3.5f), Vec3(-5.5f, 0.5f, 3) };
        for (uint i = 0; i < crates.length(); i++)
        {
            Entity@ c = Space::spawn(crates[i]);
            c.shape(SolidBox, Color(0.6f, 0.45f, 0.28f));
            c.angles = Vec3(0, float(i) * 23, 0);
            barn.insertLast(c);
        }
        for (int i = 0; i < 2; i++)
        {
            Entity@ r = Space::spawn(Vec3(-1 + float(i) * 2.5f, 0, -1 + float(i)));
            r.model(robot);
            r.animate(i == 0 ? "idle" : "walk");
            r.angles = Vec3(0, 60 + float(i) * 120, 0);
            barn.insertLast(r);
        }

        // The stage: a floor, columns, dancers, three spotlights and lanterns round the edge.
        Mesh@ floor = Mesh();
        floor.plane(60, 60, 30, Color(0.5f, 0.5f, 0.52f));
        Entity@ ground = Space::spawn(Vec3(0, -100, 0));
        ground.mesh(floor);
        stage.insertLast(ground);
        for (int i = 0; i < 6; i++)
        {
            float a = float(i) * 1.047f;
            Entity@ c = Space::spawn(Vec3(cos(a) * 7, -100 + 2, sin(a) * 7));
            c.shape(SolidCylinder, Color(0.7f, 0.68f, 0.64f));
            c.size = Vec3(0.8f, 4, 0.8f);
            stage.insertLast(c);
            Entity@ r = Space::spawn(Vec3(cos(a + 0.5f) * 3, -100, sin(a + 0.5f) * 3));
            r.model(robot);
            r.animate("dance");
            stage.insertLast(r);
        }
        array<Color> colors = { Color(3, 0.9f, 0.75f), Color(3, 2.85f, 2.55f), Color(0.9f, 1.5f, 3) };
        for (int i = 0; i < 3; i++)
        {
            Entity@ s = Space::spawn(Vec3(-8 + i * 8, -100 + 9, 8));
            s.spotlight(colors[i], 36, 24, 0.35f, i == 1);
            s.glow(0.3f, colors[i]);
            spots.insertLast(s);
            stage.insertLast(s);
        }
        for (int i = 0; i < 6; i++)
        {
            float a = float(i) * 1.047f + 0.5f;
            Entity@ l = Space::spawn(Vec3(cos(a) * 11, -100 + 1.4f, sin(a) * 11));
            Color c = hsv(float(i) / 6, 0.6f, 1);
            l.shape(SolidSphere, c);
            l.size = Vec3(0.3f, 0.3f, 0.3f);
            l.glow(1, c);
            l.light(c, 5);
            stage.insertLast(l);
        }
        show();
    }

    // One or the other, the one not shown hidden; the stage is a hundred metres down, out of the barn's way.
    void show()
    {
        for (uint i = 0; i < barn.length(); i++)
            barn[i].visible = !night;
        for (uint i = 0; i < stage.length(); i++)
            stage[i].visible = night;
        if (night)
        {
            Space::sky(Color(0.01f, 0.01f, 0.03f), Color(0.02f, 0.02f, 0.04f));
            Space::sun(Vec3(0.3f, 0.9f, 0.2f), Color(0, 0, 0));
            Space::ambient(Color(0.03f, 0.035f, 0.05f), Color(0.02f, 0.02f, 0.02f));
            Space::shadows(0, 20);
            Space::haze(0.06f, Color(0.9f, 0.92f, 1));
            Space::hazeAhead = 0.25f;   // stage smoke: seen from the side as much as from ahead
        }
        else
        {
            Space::sky(Color(0.32f, 0.52f, 0.82f), Color(0.8f, 0.85f, 0.9f));
            Space::sun(Vec3(0.85f, 0.42f, 0.3f), Color(2.2f, 1.9f, 1.4f));
            Space::ambient(Color(0.07f, 0.06f, 0.05f), Color(0.05f, 0.04f, 0.03f));
            Space::shadows(1, 24);
            Space::haze(0.05f, Color(1, 0.88f, 0.7f));
            Space::hazeAhead = 0.6f;
        }
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
        {
            night = !night;
            show();
        }
        for (uint i = 0; i < spots.length(); i++)
        {
            float a = t * (0.5f + float(i) * 0.17f) + float(i) * 2.1f;
            Vec3 at(cos(a) * 4, -100, sin(a) * 3);
            spots[i].orientation = lookRotation(at - spots[i].place);
        }
        float c = t * 0.1f;
        if (night)
            Space::camera(Vec3(sin(c) * 12, -100 + 2.5f, cos(c) * 12), Vec3(0, -100 + 3.5f, 0), 70);
        else
            Space::camera(Vec3(-7, 1.8f + sin(c * 2) * 0.3f, sin(c) * 2), Vec3(8, 2.6f, sin(c * 1.3f) * 3), 65);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 820, 96, 12, Color(0, 0, 0, 0.45f));
        string what = night ? "Night: spotlights sweeping a stage in smoke" : "Day: dust in a barn, the sun coming in in shafts";
        c.text(font, what + (Space::hazes ? "" : " (as fog here)"), 40, 32);
        c.text(font, "Accept: " + (night ? "day" : "night"), 40, 72);
    }
}
