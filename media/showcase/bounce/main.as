// Light probes: a room with one window, the sun coming in through it onto the floor. Found every metre across the
// room (kept with the screen in light.json; Up finds them again, a few each frame), the light from all round lights each thing by those near it: the room is darker than the open air,
// lit by the sunny patch on the floor, and what is near the red wall is redder, and near the green wall greener, the
// dancers too as they move. Accept turns them off, to see the room lit by the sky's and the ground's light everywhere,
// as it was without. Where the GPU can, each pixel is lit by the probes round it, so the floor reddens only by the red
// wall; Down lights each thing by those round its middle instead, as the Xboxes do.

class BounceScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ robot = Assets::model("shared:model/robot.glb");
    Model@ column = Assets::model("shared:model/column.glb");
    float t = 0;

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
        Space::sun(Vec3(0.8f, 0.45f, 0.25f), Color(1.4f, 1.3f, 1.12f));
        Space::ambient(Color(0.5f, 0.56f, 0.68f), Color(0.3f, 0.28f, 0.25f));
        Space::shadows(1, 16);

        // The ground outside, and the room: ten metres each way and four high, a window in the wall the sun is on.
        Mesh@ ground = Mesh();
        ground.plane(80, 80, 10, Color(0.55f, 0.6f, 0.45f));
        Space::spawn(Vec3(0, -0.01f, 0)).mesh(ground);
        Color white(0.86f, 0.85f, 0.82f);
        box(Vec3(0, -0.1f, 0), Vec3(10.6f, 0.2f, 10.6f), Color(0.8f, 0.74f, 0.64f));   // the floor
        box(Vec3(0, 4.1f, 0), Vec3(10.6f, 0.2f, 10.6f), white);                         // the ceiling
        box(Vec3(0, 2, -5.15f), Vec3(10.6f, 4, 0.3f), Color(0.85f, 0.12f, 0.1f));       // red, at the back
        box(Vec3(-5.15f, 2, 0), Vec3(0.3f, 4, 10.6f), Color(0.15f, 0.7f, 0.2f));        // green, on the left
        box(Vec3(0, 2, 5.15f), Vec3(10.6f, 4, 0.3f), white);                            // the front
        // The right, with a window seven metres wide and nearly three high.
        box(Vec3(5.15f, 0.3f, 0), Vec3(0.3f, 0.6f, 10.6f), white);
        box(Vec3(5.15f, 3.7f, 0), Vec3(0.3f, 0.8f, 10.6f), white);
        box(Vec3(5.15f, 2, -4.4f), Vec3(0.3f, 2.8f, 1.8f), white);
        box(Vec3(5.15f, 2, 4.4f), Vec3(0.3f, 2.8f, 1.8f), white);

        // In it: columns, a ball, a crate, and two dancers.
        for (int i = 0; i < 2; i++)
        {
            Space::spawn(Vec3(-3, 0, i == 0 ? -3.0f : 2.5f)).model(column);
        }
        Entity@ ball = Space::spawn(Vec3(-3.6f, 0.7f, -0.4f));
        ball.shape(SolidSphere, White);
        ball.size = Vec3(1.4f, 1.4f, 1.4f);
        box(Vec3(1.5f, 0.5f, -3.5f), Vec3(1, 1, 1), Color(0.9f, 0.88f, 0.84f)).orientation = Quat(Vec3(0, 1, 0), 25);
        for (int i = 0; i < 2; i++)
        {
            Entity@ r = Space::spawn(Vec3(i == 0 ? -1.5f : 1.8f, 0, i == 0 ? -1.2f : 1.0f));
            r.model(robot);
            r.animate("dance");
            r.orientation = Quat(Vec3(0, 1, 0), i == 0 ? 40 : -70);
        }

        // A probe every metre inside the room: found before and kept with the screen, as a game would; or found over
        // the frames to come if they aren't there.
        if (!Space::useLightProbes(Assets::read("asset:light.json")))
            bake();
    }

    void bake()
    {
        Space::bakeLight(Vec3(0, 2, 0), Vec3(9.6f, 3.6f, 9.6f), 1);
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
        {
            Space::lightProbes = !Space::lightProbes;
        }
        if (Input::pressed("down"))
        {
            Space::lightProbesEachPixel = !Space::lightProbesEachPixel;
        }
        if (Input::pressed("up") && !Space::lightBaking)
        {
            bake();
        }
        float a = sin(t * 0.15f) * 0.35f;
        Space::camera(Vec3(4.4f * cos(0.75f + a), 2.4f, 4.4f * sin(0.75f + a)), Vec3(-1.5f, 1.1f, -1.5f), 75);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 820, 96, 12, Color(0, 0, 0, 0.45f));
        string said;
        if (Space::lightBaking)
            said = "Finding the light from all round: " + int(Space::lightBaked * 100) + "%";
        else if (Space::lightProbeCount == 0)
            said = "This GPU can't find light probes: the sky's and the ground's light everywhere";
        else if (Space::lightProbes)
            said = Space::lightProbeCount + " light probes, " + (Space::lightProbesInPixels ? "each pixel" : "each thing") + " lit by those round it: redder by the red wall";
        else
            said = "No light probes: the sky's and the ground's light everywhere";
        c.text(font, said, 40, 32);
        string down = Space::lightProbesInPixels ? "    Down: each thing" : Space::lightProbesEachPixel ? "" : "    Down: each pixel";
        c.text(font, "Accept: light probes " + (Space::lightProbes ? "off" : "on") + "    Up: find them again" + down, 40, 72);
    }
}
