// Fracture: engine:fracture.as's shatter() breaks a box into pieces where it is hit, each a body of its own, smaller
// near the hit. A wall that a ball goes through, a pane broken where it is struck, and crates that burst as they land.

#include "engine:fracture.as"

class FractureScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 26);
    Font@ big = Assets::font("engine:freesans.sfn", 54);
    array<string> names = { "A wall", "A pane", "Crates" };
    array<string> notes = { "Each block the ball touches breaks", "Broken where it is struck, small there", "Each bursts as it lands" };
    uint scene = 0;
    float shownFor = 0, since = 0, turn = 0;
    array<Entity@> things, whole;
    array<Color> colors;
    Entity@ ball;
    // The original Xbox breaks things into fewer pieces, kept for less long: each piece is a body of its own.
    bool og = App::platform == "Original Xbox";

    void onEnter()
    {
        Mesh@ floor = Mesh();
        for (int z = -8; z < 8; z++)
            for (int x = -8; x < 8; x++)
            {
                float a = float(x) * 2, b = float(z) * 2;
                floor.quad(Vec3(a, 0, b + 2), Vec3(a + 2, 0, b + 2), Vec3(a + 2, 0, b), Vec3(a, 0, b), (x + z) % 2 == 0 ? Color(0.42f, 0.44f, 0.46f) : Color(0.36f, 0.38f, 0.4f));
            }
        Space::spawn(Vec3(0, 0, 0)).mesh(floor);
        Space::ground(0);
        Space::sky(Color(0.3f, 0.45f, 0.7f), Color(0.84f, 0.86f, 0.9f));
        Space::fog(Color(0.84f, 0.86f, 0.9f), 22, 55);
        Space::sun(Vec3(-0.5f, 0.8f, 0.5f), Color(1.0f, 0.95f, 0.85f));
        Space::ambient(Color(0.45f, 0.5f, 0.6f), Color(0.2f, 0.2f, 0.2f));
        Space::shadows(0.6f, 18);
        use(0);
    }

    Entity@ block(const Vec3 &in at, const Vec3 &in size, const Color &in color, float mass, bool breaks = true)
    {
        Entity@ e = Space::spawn(at);
        e.shape(SolidBox, color);
        e.size = size;
        e.cube(Vec3(1, 1, 1));
        e.mass = mass;
        e.gravity = mass > 0 ? 1 : 0;
        e.wall = mass <= 0;
        e.friction = 0.7f;
        things.insertLast(e);
        if (breaks)
        {
            whole.insertLast(e);
            colors.insertLast(color);
        }
        return e;
    }

    void use(uint n)
    {
        for (uint i = 0; i < things.length(); i++)
            if (things[i] !is null)
                things[i].destroy();
        things.resize(0);
        whole.resize(0);
        colors.resize(0);
        @ball = null;
        scene = n;
        shownFor = since = 0;
        if (n == 0)
        {
            for (int y = 0; y < 4; y++)
                for (int x = 0; x < 4; x++)
                    block(Vec3(-1.5f + x + (y % 2) * 0.25f, 0.35f + y * 0.7f, 0), Vec3(0.98f, 0.68f, 0.5f), hsv(0.04f + random(0, 0.03f), 0.55f, 0.75f + random(0, 0.1f)), 6);
        }
        else if (n == 1)
        {
            block(Vec3(-1.6f, 1.25f, 0), Vec3(0.12f, 2.5f, 0.12f), Color(0.3f, 0.3f, 0.32f), 0, false);
            block(Vec3(1.6f, 1.25f, 0), Vec3(0.12f, 2.5f, 0.12f), Color(0.3f, 0.3f, 0.32f), 0, false);
            block(Vec3(0, 2.44f, 0), Vec3(3.3f, 0.12f, 0.12f), Color(0.3f, 0.3f, 0.32f), 0, false);
            block(Vec3(0, 1.24f, 0), Vec3(3.0f, 2.2f, 0.04f), Color(0.62f, 0.8f, 0.88f), 0);
        }
    }

    void throwBall(const Vec3 &in from, const Vec3 &in velocity, float size)
    {
        @ball = Space::spawn(from);
        ball.shape(SolidSphere, Color(0.25f, 0.25f, 0.28f));
        ball.size = Vec3(size, size, size);
        ball.sphere(0.5f);
        ball.mass = 40;
        ball.gravity = 1;
        ball.motion = velocity;
        ball.shine = 0.8f;
        things.insertLast(ball);
    }

    // Whether a ball this big is in a box.
    bool touches(Entity@ box, const Vec3 &in at, float radius)
    {
        Vec3 d = box.orientation.inverse() * (at - box.place);
        Vec3 h = box.size * 0.5f + Vec3(radius, radius, radius) * 1.05f;
        return abs(d.x) < h.x && abs(d.y) < h.y && abs(d.z) < h.z;
    }

    void breakOne(uint i, const Vec3 &in at, uint pieces, float push)
    {
        Entity@ e = whole[i];
        Color c = colors[i];
        whole.removeAt(i);
        colors.removeAt(i);
        things.removeAt(things.findByRef(e));
        array<Entity@>@ bits = shatter(e, pieces, at, push, c, Color(min(1.0f, c.r * 1.2f + 0.15f), min(1.0f, c.g * 1.2f + 0.15f), min(1.0f, c.b * 1.2f + 0.15f)));
        for (uint k = 0; k < bits.length(); k++)
        {
            bits[k].lifetime = og ? 4 : 9;
            things.insertLast(bits[k]);
        }
    }

    void update(float dt)
    {
        shownFor += dt;
        since += dt;
        if (Input::pressed("right") || (shownFor > 5.5f && !Input::usingPad && !Input::hasMouse))
            use((scene + 1) % 3);
        else if (Input::pressed("left"))
            use((scene + 2) % 3);

        if (scene == 0 && ball is null && since > 0.8f)
            throwBall(Vec3(0.3f, 1.2f, 7), Vec3(0, 1.5f, -12), 0.7f);
        if (scene == 1 && ball is null && since > 0.8f)
            throwBall(Vec3(0.5f, 1.6f, 6), Vec3(-0.1f, 0.6f, -10), 0.3f);
        if (scene == 2 && since > 0.7f && whole.length() < 6)
        {
            since = 0;
            block(Vec3(random(-1.5f, 1.5f), 4.5f, random(-1, 1)), Vec3(0.8f, 0.8f, 0.8f), hsv(0.08f, 0.5f, 0.7f + random(0, 0.15f)), 10).turning = Vec3(random(-60, 60), random(-60, 60), 0);
        }
        // What the ball touches breaks; a falling crate breaks as it lands.
        for (uint i = whole.length(); i-- > 0;)
        {
            Entity@ e = whole[i];
            if (ball !is null && touches(e, ball.place, ball.size.x * 0.5f))
                breakOne(i, ball.place, scene == 1 ? (og ? 12 : 26) : (og ? 5 : 8), scene == 1 ? 1.2f : 3);
            else if (scene == 2 && e.place.y < 0.75f && e.motion.y < -3)
                breakOne(i, e.place - Vec3(0, 0.4f, 0), og ? 6 : 10, 3);
        }

        turn += dt * 0.12f;
        Vec3 look(0, scene == 2 ? 0.8f : 1.3f, 0);
        float a = 0.6f + sin(turn) * 0.4f;
        Space::camera(look + Vec3(sin(a) * 7, 2.2f, cos(a) * 7), look, 55);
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
