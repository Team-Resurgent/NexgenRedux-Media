// An animation graph that goes by itself: the game only says how fast the robot moves, which way, and when to jump or
// wave. It keeps its eyes on the drone whichever way it goes, its legs a mix of walking, running, backing off and
// stepping sideways by its speed each way; links with conditions jump from wherever it is, or wave once it stands, and
// marks on its steps are heard as its feet come down.

#include "engine:states.as"

class GraphScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ small = Assets::font("engine:freesans.sfn", 17);
    Model@ robot = Assets::model("shared:model/robot.glb");
    Sound@ step = Assets::sound("shared:sound/step.wav");
    Entity@ hero;
    Entity@ drone;
    AnimationStates@ moves;
    Vec3 velocity;
    float rise = 0;
    float upward = 0;
    float flash = 0;
    array<Vec3> puffs;
    array<float> puffAges;
    array<string> names = { "idle", "walk", "run", "back", "left", "right" };
    array<Vec2> points = { Vec2(0, 0), Vec2(0, 1.5f), Vec2(0, 4), Vec2(0, -1.5f), Vec2(-1.5f, 0), Vec2(1.5f, 0) };

    void onEnter()
    {
        Mesh@ floor = Mesh();
        for (int z = -8; z < 8; z++)
            for (int x = -12; x < 12; x++)
            {
                float a = float(x) * 2, b = float(z) * 2;
                floor.quad(Vec3(a, 0, b + 2), Vec3(a + 2, 0, b + 2), Vec3(a + 2, 0, b), Vec3(a, 0, b), (x + z) % 2 == 0 ? Color(0.38f, 0.4f, 0.46f) : Color(0.32f, 0.34f, 0.4f));
            }
        Space::spawn(Vec3(0, 0, 0)).mesh(floor);
        Space::ground(0);
        Space::sky(Color(0.3f, 0.36f, 0.62f), Color(0.84f, 0.8f, 0.86f));
        Space::fog(Color(0.84f, 0.8f, 0.86f), 25, 60);
        Space::sun(Vec3(0.4f, 0.9f, 0.6f), Color(0.95f, 0.9f, 0.82f));
        Space::shadows(0.65f, 18);

        @hero = Space::spawn(Vec3(0, 0, 1));
        hero.model(robot);
        @drone = Space::spawn(Vec3(0, 1.6f, -3));
        drone.shape(SolidSphere, Color(0.3f, 0.9f, 1));
        drone.size = Vec3(0.3f, 0.3f, 0.3f);
        drone.glowing = 1;
        drone.shadow = false;
        drone.light(Color(0.3f, 0.85f, 1), 5);

        // Its legs mixed by how fast it goes sideways and ahead of where it faces.
        @moves = AnimationStates(hero);
        moves.addBlend("move", names, points, "side", "ahead");
        moves.add("jump", "jump", false, "move");
        moves.add("wave", "wave", false, "move");
        // From any state it jumps when asked; it waves only standing, and stops if it sets off.
        moves.link("*", "jump", 0.1f).when("jump");
        moves.link("jump", "move", 0.2f);
        moves.link("move", "wave", 0.3f).when("wave").when("speed", "<", 0.4f);
        moves.link("wave", "move", 0.25f).when("speed", ">", 0.6f);
        // A foot comes down a quarter of the way through each step, and the other three quarters.
        moves.mark("move", 0.25f, "step");
        moves.mark("move", 0.75f, "step");
        @moves.entered = AnimationEntered(this.onState);
        moves.start("move");
    }

    void onState(const string &in state)
    {
        flash = 1;
        if (state == "jump")
            upward = 4.2f;
    }

    void update(float dt)
    {
        // The drone wanders; the robot faces it whichever way it walks.
        drone.place = Vec3(sin(App::time * 0.45f) * 7, 1.6f + sin(App::time * 1.7f) * 0.3f, -3.5f + cos(App::time * 0.3f) * 2);
        Vec3 wanted = Vec3(Input::move.x, 0, Input::move.y) * 3.2f;
        velocity += (wanted - velocity) * clamp(dt * 5, 0, 1);
        Vec3 at = hero.place + velocity * dt;
        at.x = clamp(at.x, -10, 10);
        at.z = clamp(at.z, -7, 6);
        // Up and down by itself in a jump.
        rise = max(0.0f, rise + upward * dt);
        upward = rise > 0 ? upward - 14 * dt : 0;
        at.y = rise;
        hero.place = at;
        Vec3 ahead = drone.place - hero.place;
        ahead.y = 0;
        ahead = ahead.normalized();
        hero.face(ahead);
        Vec3 left(ahead.z, 0, -ahead.x);

        moves.set("side", -velocity.dot(left));
        moves.set("ahead", velocity.dot(ahead));
        moves.set("speed", velocity.length());
        if (Input::pressed("accept"))
            moves.trigger("jump");
        if (Input::pressed("alternate"))
            moves.trigger("wave");
        moves.update(dt);
        if (moves.happened("step") && velocity.length() > 0.3f && rise == 0)
        {
            step.play(0.35f, 0, random(0.9f, 1.1f));
            puffs.insertLast(hero.place);
            puffAges.insertLast(0);
        }
        for (int i = int(puffs.length()) - 1; i >= 0; i--)
        {
            puffAges[i] += dt;
            if (puffAges[i] > 0.6f)
            {
                puffs.removeAt(i);
                puffAges.removeAt(i);
            }
        }
        flash = max(0.0f, flash - dt * 2);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        float narrower = max(0.0f, 16.0f / 9 - c.width / c.height);
        Space::camera(Vec3(0, 5.5f + narrower * 4, 10 + narrower * 10), Vec3(0, 0.9f, -1), 52);
        Space::draw(c);
        for (uint i = 0; i < puffs.length(); i++)
        {
            Vec2 p;
            if (Space::toScreen(puffs[i], p))
                c.ring(p.x, p.y, 10 + puffAges[i] * 60, 3, Color(1, 1, 1, 0.6f * (1 - puffAges[i] / 0.6f)));
        }
        drawGraph(c, 24, 22);
        drawPlane(c, c.width - 254, 22);
        c.roundRect(20, 660, c.width - 40, 42, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Stick: move, facing the drone   Accept: jump   Alternate: wave (standing)", 40, 668);
    }

    // The states, the links between them and where it is.
    void drawGraph(Canvas@ c, float x, float y)
    {
        c.roundRect(x, y, 380, 214, 16, Color(0, 0, 0, 0.45f));
        array<string> states = { "move", "jump", "wave" };
        array<Vec2> at = { Vec2(x + 60, y + 104), Vec2(x + 250, y + 50), Vec2(x + 250, y + 158) };
        Color line(1, 1, 1, 0.45f);
        c.line(at[0].x, at[0].y, at[1].x, at[1].y, 2, line);
        c.line(at[0].x, at[0].y, at[2].x, at[2].y, 2, line);
        // "*": from anywhere to jump.
        c.line(at[2].x, at[2].y, at[1].x, at[1].y, 2, Color(1, 0.75f, 0.3f, 0.5f));
        c.text(small, "any: jump", x + 262, y + 96);
        for (uint i = 0; i < states.length(); i++)
        {
            bool here = moves.state == states[i];
            Color fill = here ? Color(1, 0.62f, 0.25f, 0.75f + flash * 0.25f) : Color(0.2f, 0.24f, 0.32f, 0.9f);
            float w = font.measure(states[i]).x + 28;
            c.roundRect(at[i].x - w / 2, at[i].y - 18, w, 36, 12, fill);
            c.text(font, states[i], at[i].x - w / 2 + 14, at[i].y - 14);
        }
        c.text(small, "speed " + formatFloat(moves.get("speed"), "", 0, 1), x + 18, y + 150);
        c.text(small, moves.happened("step") ? "step!" : "", x + 18, y + 176);
    }

    // The blend's points, and where it is among them.
    void drawPlane(Canvas@ c, float x, float y)
    {
        float size = 230, scale = 25;
        c.roundRect(x, y, size, size, 16, Color(0, 0, 0, 0.45f));
        float mx = x + size / 2, my = y + 124;
        c.line(x + 12, my, x + size - 12, my, 1, Color(1, 1, 1, 0.3f));
        c.line(mx, y + 12, mx, y + size - 40, 1, Color(1, 1, 1, 0.3f));
        for (uint i = 0; i < points.length(); i++)
        {
            float px = mx + points[i].x * scale, py = my - points[i].y * scale;
            c.circle(px, py, 6, hsv(0.08f + float(i) * 0.12f, 0.7f, 0.95f));
            c.text(small, names[i], px + 8, py - 10);
        }
        Vec2 by = hero.blendAt;
        c.ring(clamp(mx + by.x * scale, x + 14, x + size - 14), clamp(my - by.y * scale, y + 14, y + size - 40), 9, 3, Color(1, 1, 1));
        c.text(small, "sideways, ahead", x + 14, y + size - 28);
    }
}
