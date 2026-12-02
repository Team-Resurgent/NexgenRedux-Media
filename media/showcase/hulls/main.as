// Convex hulls: entity.convex(points, pieces) gives anything a collider the shape of what it looks like, made once from
// its model, mesh or solid. Points is how many corners each hull may have; pieces, how many hulls what is hollow may be
// split into, so that things fall into a ring lying down and through one standing up. Rings, cones, cylinders and boxes
// rain onto them. Accept shows the hulls, Left and Right split the big rings or make each one hull, Up and Down give
// what falls next more corners or fewer.

class HullsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ big = Assets::font("engine:freesans.sfn", 34);
    array<Entity@> rings;
    array<Entity@> fallen;
    array<int> cornerChoices = { 6, 12, 24, 48, 64 };
    int corners = 2;
    bool split = true;
    float rain = 0;
    float t = 0;
    int dropped = 0;

    void onEnter()
    {
        Mesh@ floor = Mesh();
        for (int z = -8; z < 8; z++)
            for (int x = -8; x < 8; x++)
            {
                float a = float(x) * 2, b = float(z) * 2;
                floor.quad(Vec3(a, 0, b + 2), Vec3(a + 2, 0, b + 2), Vec3(a + 2, 0, b), Vec3(a, 0, b), (x + z) % 2 == 0 ? Color(0.34f, 0.36f, 0.42f) : Color(0.29f, 0.31f, 0.37f));
            }
        Space::spawn(Vec3()).mesh(floor);
        Space::ground(0);
        Space::sky(Color(0.2f, 0.32f, 0.55f), Color(0.85f, 0.8f, 0.75f));
        Space::fog(Color(0.85f, 0.8f, 0.75f), 25, 60);
        Space::sun(Vec3(0.4f, 0.9f, 0.3f), Color(0.95f, 0.9f, 0.82f));
        Space::shadows(0.65f, 16);

        // A big ring lying down, a basin with a hole; and one standing, an arch.
        Entity@ basin = Space::spawn(Vec3(-3.2f, 0.9f, 0));
        basin.shape(SolidTorus, Color(0.85f, 0.62f, 0.3f));
        basin.size = Vec3(6, 6, 6);
        basin.shine = 0.4f;
        rings.insertLast(basin);
        Entity@ arch = Space::spawn(Vec3(3.6f, 2.6f, 0));
        arch.shape(SolidTorus, Color(0.4f, 0.7f, 0.85f));
        arch.size = Vec3(5.6f, 5.6f, 5.6f);
        arch.angles = Vec3(90, 0, 0);
        arch.shine = 0.4f;
        rings.insertLast(arch);
        hullRings();
    }

    void hullRings()
    {
        for (uint i = 0; i < rings.length(); i++)
        {
            rings[i].convex(32, split ? 8 : 1);
            rings[i].wall = true;
        }
    }

    void drop()
    {
        dropped++;
        int which = dropped % 4;
        bool overArch = dropped % 3 == 0;
        Vec3 at = overArch ? Vec3(3.6f + random(-0.4f, 0.4f), 7, random(-0.4f, 0.4f)) : Vec3(-3.2f + random(-1.6f, 1.6f), 7, random(-1.6f, 1.6f));
        Entity@ e = Space::spawn(at);
        array<Solid> solids = { SolidTorus, SolidCone, SolidCylinder, SolidBox };
        e.shape(solids[which], hsv(float(dropped) * 0.07f, 0.6f, 0.95f));
        float s = random(0.5f, 0.8f);
        e.size = which == 0 ? Vec3(s * 1.3f, s * 1.3f, s * 1.3f) : Vec3(s, s * random(0.8f, 1.4f), s);
        e.angles = Vec3(random(0, 360), random(0, 360), 0);
        // A small ring as one hull: its hole doesn't matter, and one is quicker.
        e.convex(cornerChoices[corners], 1);
        e.mass = 1;
        e.gravity = 1;
        e.bounce = 0.15f;
        e.shine = 0.5f;
        e.lifetime = 14;
        fallen.insertLast(e);
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
            Space::showShapes = !Space::showShapes;
        if (Input::pressed("left") || Input::pressed("right"))
        {
            split = !split;
            hullRings();
        }
        if (Input::pressed("up"))
            if (corners + 1 < int(cornerChoices.length())) corners++;
        if (Input::pressed("down"))
            if (corners > 0) corners--;
        rain -= dt;
        if (rain <= 0)
        {
            rain = 0.35f;
            drop();
        }
        float c = t * 0.08f;
        Space::camera(Vec3(sin(c) * 13, 7.5f, cos(c) * 13), Vec3(0, 1.2f, 0));
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 900, 136, 12, Color(0, 0, 0, 0.5f));
        c.text(big, "Convex Hulls", 40, 30);
        c.text(font, split ? "The big rings split in pieces: things fall in and through" : "The big rings each one hull: their holes are filled", 40, 76);
        c.text(font, "Accept: hulls " + (Space::showShapes ? "hidden" : "shown") + "    Left, right: split    Up, down: " + formatInt(cornerChoices[corners]) + " corners", 40, 112);
    }
}
