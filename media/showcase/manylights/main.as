// Many lights: Space::manyLights lets a view have up to 128, each part of the picture lit by those that reach it,
// so a hundred little lights drift over a square of columns and dancers, each lighting what it passes. Without it,
// only the 16 nearest shine, each thing lit by its 8 strongest. Space::moreShadows lets more lights cast shadows,
// each in tiles of a map of their own: here four spotlights and two lanterns besides the usual nearest two.

class Drifter
{
    Entity@ entity;
    Vec3 middle;
    float speed, phase, reach;
}

class ManyLightsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ robot = Assets::model("shared:model/robot.glb");
    Model@ column = Assets::model("shared:model/column.glb");
    array<Drifter@> drifters;
    array<Entity@> spots;
    array<Entity@> lanterns;
    float t = 0;
    float yaw = 0.5f;

    void onEnter()
    {
        Space::sky(Color(0.02f, 0.025f, 0.06f), Color(0.05f, 0.05f, 0.09f));
        Space::sun(Vec3(0.3f, 0.9f, 0.2f), Color(0.03f, 0.035f, 0.06f));
        Space::ambient(Color(0.035f, 0.04f, 0.07f), Color(0.02f, 0.02f, 0.03f));
        Space::shadows(0, 20);
        Space::manyLights = true;
        Space::moreShadows = 6;
        Mesh@ floor = Mesh();
        for (int z = -12; z < 12; z++)
            for (int x = -12; x < 12; x++)
                floor.quad(Vec3(x * 2, 0, z * 2 + 2), Vec3(x * 2 + 2, 0, z * 2 + 2), Vec3(x * 2 + 2, 0, z * 2), Vec3(x * 2, 0, z * 2), (x + z) % 2 == 0 ? Color(0.62f, 0.6f, 0.57f) : Color(0.5f, 0.49f, 0.47f));
        Space::spawn(Vec3()).mesh(floor);
        // Columns in rows, and dancers between them.
        for (int z = -2; z <= 2; z++)
            for (int x = -2; x <= 2; x++)
            {
                if (x == 0 && z == 0)
                    continue;
                Space::spawn(Vec3(x * 6, 0, z * 6)).model(column);
            }
        for (int i = 0; i < 8; i++)
        {
            float a = float(i) * 0.785f + 0.39f;
            Entity@ r = Space::spawn(Vec3(cos(a) * (i % 2 == 0 ? 3.0f : 9.0f), 0, sin(a) * (i % 2 == 0 ? 3.0f : 9.0f)));
            r.model(robot);
            r.animate("dance");
        }
        // A hundred little lights, each its own colour, drifting about a place of its own.
        for (int i = 0; i < 100; i++)
        {
            Drifter d;
            d.middle = Vec3(random(-14, 14), random(0.4f, 2.2f), random(-14, 14));
            d.speed = random(0.3f, 0.9f);
            d.phase = random(0, 6.28f);
            d.reach = random(1, 3);
            @d.entity = Space::spawn(d.middle);
            Color c = hsv(random(0, 1), 0.75f, 1);
            d.entity.glow(0.07f, c);
            d.entity.light(c, random(2.5f, 4));
            drifters.insertLast(d);
        }
        // Four spotlights sweeping, and two lanterns wandering, all casting shadows.
        array<Color> colors = { Color(1.8f, 0.8f, 0.6f), Color(0.8f, 1.2f, 1.8f), Color(1.1f, 1.8f, 0.9f), Color(1.8f, 1.5f, 0.9f) };
        for (int i = 0; i < 4; i++)
        {
            Entity@ s = Space::spawn(Vec3(i < 2 ? -8 : 8, 7, i % 2 == 0 ? -8 : 8));
            s.spotlight(colors[i], 30, 22, 0.35f, true);
            s.glow(0.25f, colors[i]);
            spots.insertLast(s);
        }
        for (int i = 0; i < 2; i++)
        {
            Entity@ l = Space::spawn(Vec3(0, 1.6f, 0));
            Color c = i == 0 ? Color(1, 0.7f, 0.35f) : Color(0.55f, 0.8f, 1);
            l.glow(0.18f, c);
            l.light(c, 9, true);
            lanterns.insertLast(l);
        }
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
            Space::manyLights = !Space::manyLights;
        if (Input::pressed("alternate"))
            Space::moreShadows = Space::moreShadows == 0 ? 6 : 0;
        yaw += (Input::move.x * 1.2f + 0.05f) * dt;
        for (uint i = 0; i < drifters.length(); i++)
        {
            Drifter@ d = drifters[i];
            float a = t * d.speed + d.phase;
            d.entity.place = d.middle + Vec3(cos(a) * d.reach, sin(a * 1.7f) * 0.3f, sin(a * 0.8f) * d.reach);
        }
        for (uint i = 0; i < spots.length(); i++)
        {
            float a = t * (0.35f + float(i) * 0.07f) + float(i) * 1.6f;
            Vec3 aim(cos(a) * 4.5f, 0, sin(a) * 4.5f);
            spots[i].orientation = lookRotation(aim - spots[i].place);
        }
        for (uint i = 0; i < lanterns.length(); i++)
        {
            float a = t * 0.4f + float(i) * 3.14f;
            lanterns[i].place = Vec3(cos(a) * 6, 1.6f, sin(a * 1.3f) * 6);
        }
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        float narrower = max(0.0f, 16.0f / 9 - c.width / c.height);
        float far = 22 + narrower * 14;
        Space::camera(Vec3(sin(yaw) * far, 10, cos(yaw) * far), Vec3(0, 0.5f, 0), 45);
        Space::draw(c);
        c.roundRect(24, 22, 560, 70, 16, Color(0, 0, 0, 0.45f));
        c.text(font, Space::manyLights ? "106 lights, each part of the view lit by its own" : "The 16 nearest lights, each thing by its 8 strongest", 44, 30);
        c.text(font, Space::moreShadows > 0 ? "Eight lights casting shadows" : "Two lights casting shadows: the nearest of each kind", 44, 58, Color(1, 1, 1, 0.75f));
        c.roundRect(20, 660, c.width - 40, 42, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Left, right: turn   Accept: " + (Space::manyLights ? "fewer" : "many") + " lights   Alternate: " + (Space::moreShadows > 0 ? "fewer" : "more") + " shadows", 40, 668);
    }
}
