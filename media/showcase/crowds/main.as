// Crowds: engine:people.as's People walks hundreds about a square, each a copy of one of a few posed models, so they cost
// little more than copies do. They go somewhere, stand a while, keep out of each other's way, and run from the boulder
// that rolls through now and then.

#include "engine:people.as"

class CrowdsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 26);
    Font@ big = Assets::font("engine:freesans.sfn", 54);
    People@ town;
    Entity@ boulder;
    float time = 0, rollAt = 3;
    Vec3 rollFrom, rollTo;
    uint many;

    void onEnter()
    {
        Mesh@ floor = Mesh();
        for (int z = -14; z < 14; z++)
            for (int x = -14; x < 14; x++)
            {
                float a = float(x) * 2, b = float(z) * 2;
                float shade = ((x + z) % 2 == 0 ? 0.6f : 0.55f) + random(-0.03f, 0.03f);
                floor.quad(Vec3(a, 0, b + 2), Vec3(a + 2, 0, b + 2), Vec3(a + 2, 0, b), Vec3(a, 0, b), Color(shade, shade * 0.95f, shade * 0.88f));
            }
        Space::spawn(Vec3()).mesh(floor);
        Space::ground(0);
        Space::sky(Color(0.3f, 0.48f, 0.75f), Color(0.86f, 0.86f, 0.84f));
        Space::fog(Color(0.86f, 0.86f, 0.84f), 30, 80);
        Space::sun(Vec3(0.4f, 0.75f, 0.5f), Color(1.0f, 0.95f, 0.85f));
        Space::ambient(Color(0.45f, 0.5f, 0.6f), Color(0.22f, 0.2f, 0.18f));
        // The original Xbox draws as many again without shadows.
        Space::shadows(App::platform == "Original Xbox" ? 0.0f : 0.55f, 30);
        Space::copyDetail = true;
        Model@ house = Assets::model("shared:model/house.glb");
        for (int i = 0; i < 12; i++)
        {
            float a = float(i) / 12 * 6.283f;
            Entity@ h = Space::spawn(Vec3(sin(a) * 27, 0, cos(a) * 27));
            h.model(house);
            h.angles = Vec3(0, a * 57.3f + 180, 0);
            h.size = Vec3(1.6f, 1.6f, 1.6f);
        }

        @town = People(Assets::model("shared:model/robot.glb"), Vec3(-20, 0, -20), Vec3(20, 0, 20));
        town.farModel(Assets::model("shared:model/robot-far.glb"), App::platform == "Original Xbox" ? 16 : 24);
        // Fewer on the original Xbox.
        many = App::platform == "Original Xbox" ? 100 : 400;
        for (uint i = 0; i < many; i++)
            town.add(Vec3(random(-20, 20), 0, random(-20, 20)), hsv(random(0, 1), random(0.2f, 0.6f), random(0.75f, 1)), random(0.85f, 1.1f));

        @boulder = Space::spawn(Vec3(0, -10, 0));
        boulder.shape(SolidSphere, Color(0.45f, 0.42f, 0.4f));
        boulder.size = Vec3(2.4f, 2.4f, 2.4f);
        boulder.visible = false;
    }

    void update(float dt)
    {
        time += dt;
        if (time > rollAt)
        {
            float a = random(0, 6.283f);
            rollFrom = Vec3(sin(a) * 24, 1.2f, cos(a) * 24);
            rollTo = Vec3(-sin(a + random(-0.5f, 0.5f)) * 24, 1.2f, -cos(a + random(-0.5f, 0.5f)) * 24);
            rollAt = time + 14;
            boulder.visible = true;
        }
        float t = (time - (rollAt - 14)) / 6;
        if (boulder.visible && t <= 1)
        {
            Vec3 was = boulder.place;
            boulder.place = rollFrom + (rollTo - rollFrom) * t;
            Vec3 way = boulder.place - was;
            if (way.lengthSquared() > 1e-6f)
                boulder.orientation = Quat(way.cross(Vec3(0, -1, 0)).normalized(), way.length() / 1.2f * 57.3f) * boulder.orientation;
            town.fear(boulder.place, 6);
        }
        else
            boulder.visible = false;
        town.update(dt);

        float a = time * 0.08f;
        Space::camera(Vec3(sin(a) * 26, 13, cos(a) * 26), Vec3(0, 0, 0), 55);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        float a = clamp(time * 3, 0, 1) * clamp((5.3f - time) * 2 + 1, 0.35f, 1);
        c.text(big, many + " people", 60, 40, Color(1, 1, 1, a));
        c.text(font, "Each a copy of one of a few posed models, plainer ones further away", 62, 104, Color(0.95f, 0.97f, 1, 0.85f * a));
    }
}
