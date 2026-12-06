// Light that changes: the Light Probes room, polished, as the sun goes round outside, from morning low on one side of
// the window, past it high, to evening low on the other. Its light probes are found again all the time, a few each
// frame, each lit by what was found before, so the room's light from all round follows the sun: the patch of sun on
// the floor brightens the room, its bounce off the red wall comes and goes, and the reflection box's picture is taken
// again each time round. Accept stops it, to see the light from all round stay as it was while the sun moves on.

class DaylightScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ robot = Assets::model("shared:model/robot.glb");
    Model@ column = Assets::model("shared:model/column.glb");
    float t = 0;
    bool on = true;

    Entity@ box(const Vec3 &in middle, const Vec3 &in size, const Color &in color)
    {
        Entity@ e = Space::spawn(middle);
        e.shape(SolidBox, color);
        e.size = size;
        return e;
    }

    void onEnter()
    {
        Space::sky(Color(0.3f, 0.5f, 0.85f), Color(0.8f, 0.86f, 0.92f));
        Space::ambient(Color(0.5f, 0.56f, 0.68f), Color(0.3f, 0.28f, 0.25f));
        Space::shadows(1, 16);

        // The ground outside, and the room: ten metres each way and four high, a window in the wall the sun is on.
        Mesh@ ground = Mesh();
        ground.plane(80, 80, 10, Color(0.55f, 0.6f, 0.45f));
        Space::spawn(Vec3(0, -0.01f, 0)).mesh(ground);
        Color white(0.86f, 0.85f, 0.82f);
        box(Vec3(0, -0.1f, 0), Vec3(10.6f, 0.2f, 10.6f), Color(0.3f, 0.26f, 0.22f)).material(0, 0.03f);   // the floor, polished
        box(Vec3(0, 4.1f, 0), Vec3(10.6f, 0.2f, 10.6f), white);                         // the ceiling
        box(Vec3(0, 2, -5.15f), Vec3(10.6f, 4, 0.3f), Color(0.85f, 0.12f, 0.1f));       // red, at the back
        box(Vec3(-5.15f, 2, 0), Vec3(0.3f, 4, 10.6f), Color(0.15f, 0.7f, 0.2f));        // green, on the left
        box(Vec3(0, 2, 5.15f), Vec3(10.6f, 4, 0.3f), white);                            // the front
        // The right, with a window seven metres wide and nearly three high.
        box(Vec3(5.15f, 0.3f, 0), Vec3(0.3f, 0.6f, 10.6f), white);
        box(Vec3(5.15f, 3.7f, 0), Vec3(0.3f, 0.8f, 10.6f), white);
        box(Vec3(5.15f, 2, -4.4f), Vec3(0.3f, 2.8f, 1.8f), white);
        box(Vec3(5.15f, 2, 4.4f), Vec3(0.3f, 2.8f, 1.8f), white);

        for (int i = 0; i < 2; i++)
        {
            Space::spawn(Vec3(-3, 0, i == 0 ? -3.0f : 2.5f)).model(column);
        }
        // Chrome, gold, and a dancer between them.
        Entity@ ball = Space::spawn(Vec3(-1.2f, 0.8f, -1.8f));
        ball.shape(SolidSphere, Color(0.95f, 0.95f, 0.97f));
        ball.size = Vec3(1.6f, 1.6f, 1.6f);
        ball.material(1, 0.04f);
        Entity@ gold = box(Vec3(1.6f, 0.6f, -3.2f), Vec3(1.2f, 1.2f, 1.2f), Color(1, 0.78f, 0.34f));
        gold.orientation = Quat(Vec3(0, 1, 0), 25);
        gold.material(1, 0.3f);
        Entity@ r = Space::spawn(Vec3(-0.4f, 0, -3.9f));
        r.model(robot);
        r.animate("dance");
        r.orientation = Quat(Vec3(0, 1, 0), 20);

        Space::useLightProbes(Assets::read("asset:light.json"));
        // Found again all the time, as the sun goes round.
        sunAt(4);
        startRelight();
        // The room inside its walls, its picture taken from its middle; down to the floor's middle, so that it is in it.
        Space::reflectionBox(Vec3(-5, -0.2f, -5), Vec3(5, 4, 5), Vec3(0, 1.6f, 0));
    }

    // Morning to evening and back, every forty seconds (three minutes on the original Xbox, whose light is found more
    // slowly): round from one side of the window to the other, highest at noon.
    void sunAt(float time)
    {
        float length = App::platform == "Original Xbox" ? 180 : 40;
        float day = 0.5f - 0.5f * cos(time * 6.2831853f / length);
        float round = (day - 0.5f) * 2.4f;
        float high = 0.18f + 0.62f * sin(day * 3.14159265f);
        Vec3 way(cos(high) * cos(round), sin(high), cos(high) * sin(round));
        float warm = 1 - sin(day * 3.14159265f);
        Space::sun(way, Color(1.5f, 1.35f - 0.35f * warm, 1.15f - 0.6f * warm));
        Space::sky(Color(0.3f, 0.5f - 0.1f * warm, 0.85f - 0.3f * warm), Color(0.8f + 0.15f * warm, 0.86f - 0.1f * warm, 0.92f - 0.35f * warm));
    }

    // Every probe every few seconds; fewer a frame on the Xboxes, each being six small views of the room.
    void startRelight()
    {
        if (App::platform == "Original Xbox")
            Space::relight(120, 1);
        else if (App::platform == "Xbox 360")
            Space::relight(8, 4);
        else
            Space::relight(3);
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
        {
            on = !on;
            if (on)
                startRelight();
            else
                Space::relight(0);
        }
        sunAt(t + 4);
        float a = sin(t * 0.15f) * 0.4f;
        Space::camera(Vec3(4.2f * cos(0.75f + a), 1.8f, 4.2f * sin(0.75f + a)), Vec3(-1, 0.6f, -1.5f), 70);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 820, 96, 12, Color(0, 0, 0, 0.45f));
        string said;
        if (Space::lightProbeCount == 0)
            said = "No light probes: the sky's and the ground's light everywhere";
        else if (Space::relighting)
            said = "The light from all round found again all the time, as the sun goes round";
        else if (on)
            said = "This GPU can't find light probes: they stay as they were";
        else
            said = "The light from all round as it was: the sun moves on without it";
        c.text(font, said, 40, 32);
        c.text(font, "Accept: " + (Space::relighting ? "stop finding it" : "find it again as it changes"), 40, 72);
    }
}
