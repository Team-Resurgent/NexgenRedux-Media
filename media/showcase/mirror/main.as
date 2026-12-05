// Reflection boxes: the Light Probes room, its floor polished, a chrome ball and a block of gold in it. What shines
// in the room shows a picture of the room all round, taken from its middle, rather than the sky: the red wall in the
// floor at the back, the window bright in the ball, the room where it is as the camera moves, by box projection. Accept
// shows the sky in them instead, as without; Up takes the picture again. The light from all round is the probes kept
// with the Light Probes screen. Shown on Windows, Linux and macOS; the Xboxes show the sky in what shines.

class MirrorScreen : Screen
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
        // The room inside its walls, its picture taken from its middle; down to the floor's middle, so that it is in it.
        Space::reflectionBox(Vec3(-5, -0.2f, -5), Vec3(5, 4, 5), Vec3(0, 1.6f, 0));
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
        {
            Space::reflectionBoxes = !Space::reflectionBoxes;
        }
        if (Input::pressed("up"))
        {
            Space::retakeReflections();
        }
        float a = sin(t * 0.2f) * 0.5f;
        Space::camera(Vec3(4.2f * cos(0.75f + a), 1.8f, 4.2f * sin(0.75f + a)), Vec3(-1, 0.6f, -1.5f), 70);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 820, 96, 12, Color(0, 0, 0, 0.45f));
        string said;
        if (!Space::canReflect)
            said = "Reflection boxes are shown on Windows, Linux and macOS: here, the sky";
        else if (Space::reflectionsTaking)
            said = "Taking the room's picture";
        else if (Space::reflectionPicture(0) is null)
            said = "This GPU can't take the room's picture: the sky in what shines";
        else if (Space::reflectionBoxes)
            said = "A reflection box: the room in the floor, the ball and the gold";
        else
            said = "No reflection box: the sky in what shines, as if outdoors";
        c.text(font, said, 40, 32);
        c.text(font, "Accept: reflection box " + (Space::reflectionBoxes ? "off" : "on") + "    Up: take its picture again", 40, 72);
    }
}
