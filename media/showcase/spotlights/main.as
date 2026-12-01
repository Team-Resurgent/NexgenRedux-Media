// Lights in space. At night: three stage spotlights sweeping over columns and dancers, the middle one casting
// shadows; a lantern wandering among them that casts shadows all round, as six faces of a cube; and eight lanterns
// round the edge, each thing lit by as many as reach it. By day, with Accept: the sun's
// shadows, sharper near the camera where the GPU keeps a second map for them.

class SpotlightsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ robot = Assets::model("shared:model/robot.glb");
    Model@ column = Assets::model("shared:model/column.glb");
    array<Entity@> spots;
    array<Entity@> lanterns;
    Entity@ wanderer;
    bool day = false;
    float t = 0;

    void onEnter()
    {
        Mesh@ floor = Mesh();
        floor.plane(60, 60, 30, Color(0.62f, 0.6f, 0.58f));
        Space::spawn(Vec3(0, 0, 0)).mesh(floor);
        for (int i = 0; i < 6; i++)
        {
            float a = float(i) * 1.047f;
            Entity@ c = Space::spawn(Vec3(cos(a) * 6, 0, sin(a) * 6));
            c.model(column);
            Entity@ r = Space::spawn(Vec3(cos(a + 0.5f) * 3, 0, sin(a + 0.5f) * 3));
            r.model(robot);
            r.animate("dance");
        }
        array<Color> colors = { Color(1, 0.35f, 0.3f), Color(1, 0.95f, 0.85f), Color(0.35f, 0.55f, 1) };
        for (int i = 0; i < 3; i++)
        {
            Entity@ s = Space::spawn(Vec3(-8 + i * 8, 9, 8));
            s.spotlight(colors[i], 26, 32, 0.35f, i == 1);
            s.glow(0.3f, colors[i]);
            spots.insertLast(s);
        }
        for (int i = 0; i < 8; i++)
        {
            float a = float(i) * 0.785f;
            Entity@ l = Space::spawn(Vec3(cos(a) * 10, 1.2f, sin(a) * 10));
            Color c = hsv(float(i) / 8, 0.7f, 1);
            l.glow(0.25f, c);
            l.light(c, 7);
            lanterns.insertLast(l);
        }
        // One that shines all round and casts shadows every way: the dancers' and the columns' fall away from it.
        @wanderer = Space::spawn(Vec3(0, 1.6f, 0));
        wanderer.glow(0.2f, Color(1, 0.8f, 0.45f));
        wanderer.light(Color(1, 0.75f, 0.4f), 12, true);
        night();
    }

    void night()
    {
        Space::sky(Color(0.02f, 0.03f, 0.07f), Color(0.05f, 0.06f, 0.1f));
        Space::sun(Vec3(0.3f, 0.9f, 0.2f), Color(0.04f, 0.05f, 0.08f));
        Space::ambient(Color(0.05f, 0.06f, 0.1f), Color(0.03f, 0.03f, 0.04f));
        Space::shadows(0, 20);
    }

    void daytime()
    {
        Space::sky(Color(0.32f, 0.52f, 0.82f), Color(0.8f, 0.85f, 0.9f));
        Space::sun(Vec3(0.5f, 0.55f, 0.3f), Color(1, 0.95f, 0.85f));
        Space::ambient(Color(0.45f, 0.5f, 0.6f), Color(0.25f, 0.24f, 0.22f));
        Space::shadows(0.65f, 40);
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
        {
            day = !day;
            if (day) daytime(); else night();
        }
        // The spotlights sweep the stage, each its own way round.
        for (uint i = 0; i < spots.length(); i++)
        {
            float a = t * (0.5f + float(i) * 0.17f) + float(i) * 2.1f;
            Vec3 at(cos(a) * 4, 0, sin(a) * 3);
            spots[i].orientation = lookRotation(at - spots[i].place);
        }
        wanderer.place = Vec3(cos(t * 0.4f) * 4.5f, 1.6f + sin(t * 1.3f) * 0.3f, sin(t * 0.55f) * 4.5f);
        float c = t * 0.12f;
        Space::camera(Vec3(sin(c) * 15, 7, cos(c) * 15), Vec3(0, 1, 0));
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 760, 96, 12, Color(0, 0, 0, 0.45f));
        c.text(font, day ? "Day: the sun's shadows, sharper near the camera" : "Night: spotlights, and a lantern casting shadows all round", 40, 32);
        c.text(font, "Accept: " + (day ? "night" : "day"), 40, 72);
    }
}
