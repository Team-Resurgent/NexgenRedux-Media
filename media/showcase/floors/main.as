// Ways between floors: Space::navigate with three floors over each square finds the ground, the floor above it and
// the one above that, with room to stand under each, and ways between them up the ramp and the stairs. Each robot
// goes to somewhere on any floor in turn, along the way Space::path gives, drawn as it goes.

class Walker
{
    Entity@ entity;
    array<Vec3> way;
    uint next = 1;
    float waiting = 0;
    Color color;
}

class FloorsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ robot = Assets::model("shared:model/robot.glb");
    array<Walker@> walkers;
    // Places to go to, on each floor: the ground, under the first floor, on it, and on the top one.
    array<Vec3> spots = { Vec3(-7, 0, 5), Vec3(-6, 0, -1), Vec3(5, 0, 0), Vec3(8, 0, -3), Vec3(13, 0, 4),
                          Vec3(2, 3, -2), Vec3(8, 3, -3.5f), Vec3(1.5f, 3, 0.5f), Vec3(6, 6, 3), Vec3(9, 6, 0) };
    bool showWays = true;
    float yaw = 0.6f;

    void onEnter()
    {
        Space::ground(0);
        Space::sky(Color(0.3f, 0.45f, 0.7f), Color(0.85f, 0.86f, 0.84f));
        Space::sun(Vec3(0.5f, 0.85f, 0.35f), Color(1, 0.95f, 0.86f));
        Space::shadows(0.65f, 24);
        Mesh@ floor = Mesh();
        for (int z = -10; z < 10; z++)
            for (int x = -10; x < 12; x++)
                floor.quad(Vec3(x * 2, 0, z * 2 + 2), Vec3(x * 2 + 2, 0, z * 2 + 2), Vec3(x * 2 + 2, 0, z * 2), Vec3(x * 2, 0, z * 2), (x + z) % 2 == 0 ? Color(0.42f, 0.45f, 0.4f) : Color(0.36f, 0.39f, 0.35f));
        Space::spawn(Vec3()).mesh(floor);

        Color stone(0.78f, 0.74f, 0.68f), wood(0.62f, 0.45f, 0.3f), dark(0.45f, 0.43f, 0.42f);
        // The first floor, three metres up, on pillars, and the top one over part of it.
        block(Vec3(5, 2.85f, 0), Vec3(10, 0.3f, 10), stone);
        block(Vec3(7, 5.85f, 2), Vec3(6, 0.3f, 6), stone);
        for (int i = 0; i < 4; i++)
        {
            float x = i % 2 == 0 ? 0.3f : 9.7f, z = i < 2 ? -4.7f : 4.7f;
            block(Vec3(x, 1.35f, z), Vec3(0.5f, 2.7f, 0.5f), dark);
            block(Vec3(i % 2 == 0 ? 4.3f : 9.7f, 4.35f, i < 2 ? -0.7f : 4.7f), Vec3(0.4f, 2.7f, 0.4f), dark);
        }
        // A ramp up to the first floor at its side, and stairs from it to the top.
        Entity@ ramp = block(Vec3(-3.97f, 1.41f, -4), Vec3(8.8f, 0.2f, 2), wood);
        ramp.angles = Vec3(0, 0, 20.56f);
        for (int k = 0; k < 10; k++)
        {
            float top = 3 + 0.3f * float(k + 1);
            block(Vec3(0.2f + 0.4f * float(k), (3 + top) * 0.5f, 3), Vec3(0.4f, top - 3, 2), k % 2 == 0 ? wood : Color(0.56f, 0.4f, 0.27f));
        }
        Space::navigate(Vec3(2, 0, 0), 32, 0.5f, 0.6f, 0xFFFD, 3);
        Space::showNavigation = true;

        array<Color> colors = { Color(1, 0.6f, 0.25f), Color(0.4f, 0.8f, 1), Color(0.6f, 1, 0.5f), Color(1, 0.5f, 0.8f) };
        for (uint i = 0; i < 4; i++)
        {
            Walker w;
            @w.entity = Space::spawn(spots[i * 2]);
            w.entity.model(robot);
            w.entity.color = colors[i];
            w.entity.size = Vec3(0.85f, 0.85f, 0.85f);
            w.color = colors[i];
            w.waiting = float(i) * 0.4f;
            walkers.insertLast(w);
        }
    }

    Entity@ block(const Vec3 &in at, const Vec3 &in size, const Color &in color)
    {
        Entity@ e = Space::spawn(at);
        e.shape(SolidBox, color);
        e.size = size;
        e.cube(Vec3(1, 1, 1), 2);
        e.wall = true;
        return e;
    }

    void update(float dt)
    {
        if (Input::pressed("accept"))
            Space::showNavigation = !Space::showNavigation;
        if (Input::pressed("alternate"))
            showWays = !showWays;
        yaw += (Input::move.x * 1.2f + 0.08f) * dt;
        for (uint i = 0; i < walkers.length(); i++)
        {
            Walker@ w = walkers[i];
            if (w.next >= w.way.length())
            {
                w.entity.animate("idle");
                w.waiting -= dt;
                if (w.waiting <= 0)
                {
                    // Somewhere else, on another floor most likely.
                    Vec3 to = spots[uint(random(0, float(spots.length()) - 0.01f))];
                    Space::path(w.entity.place, to, w.way);
                    w.next = 1;
                    w.waiting = random(0.8f, 2);
                }
                continue;
            }
            w.entity.animate("walk");
            Vec3 at = w.entity.place, goal = w.way[w.next];
            Vec3 d = goal - at;
            float flat = Vec3(d.x, 0, d.z).length(), go = 1.6f * dt;
            if (flat <= go || flat < 0.01f)
            {
                w.entity.place = goal;
                w.next++;
            }
            else
            {
                // Along the ground of the way, its height following the leg.
                w.entity.place = at + d * (go / flat);
                w.entity.face(Vec3(d.x, 0, d.z), clamp(dt * 10, 0, 1));
            }
            if (showWays)
                for (uint k = w.next - 1; k + 1 < w.way.length(); k++)
                    Space::debugLine(w.way[k] + Vec3(0, 0.08f, 0), w.way[k + 1] + Vec3(0, 0.08f, 0), w.color);
        }
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        float narrower = max(0.0f, 16.0f / 9 - c.width / c.height);
        float far = 17 + narrower * 12;
        Vec3 middle(3, 2, 0);
        Space::camera(middle + Vec3(sin(yaw) * far, 8.5f, cos(yaw) * far), middle, 45);
        Space::draw(c);
        c.roundRect(24, 22, 520, 70, 16, Color(0, 0, 0, 0.45f));
        c.text(font, "Three floors over each square: ground, middle, top", 44, 30);
        c.text(font, "Green: the top at each square   Blue: under another", 44, 58, Color(1, 1, 1, 0.75f));
        c.roundRect(20, 660, c.width - 40, 42, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Left, right: turn   Accept: " + (Space::showNavigation ? "hide" : "show") + " the floors   Alternate: " + (showWays ? "hide" : "show") + " the ways", 40, 668);
    }
}
