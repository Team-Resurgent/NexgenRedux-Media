// Copies: one entity for each kind of thing, its look drawn again at thousands of places, each placed, turned, sized
// and tinted. Far cheaper than an entity each, and drawn all at once where the GPU can. The mushrooms bob, each
// copy moved every frame; Accept adds more of everything.

class CopiesScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    array<Entity@> kinds;
    array<float> sizes = { 0.9f, 1.2f, 1.0f, 0.5f };
    Entity@ mushrooms;
    array<Vec3> bobbing;
    uint total = 0;
    float t = 0;
    uint seed = 7;

    float next()
    {
        seed = seed * 1664525 + 1013904223;
        return float(seed >> 8) / 16777216.0f;
    }

    void onEnter()
    {
        Space::sky(Color(0.32f, 0.5f, 0.78f), Color(0.78f, 0.84f, 0.88f));
        Space::sun(Vec3(0.4f, 0.75f, 0.5f), Color(1, 0.95f, 0.85f));
        Space::ambient(Color(0.45f, 0.52f, 0.62f), Color(0.25f, 0.24f, 0.2f));
        Space::fog(Color(0.75f, 0.82f, 0.87f), 40, 140);
        Space::shadows(0.5f, 40);
        Mesh@ ground = Mesh();
        ground.plane(300, 300, 30, Color(0.34f, 0.46f, 0.28f));
        Space::spawn(Vec3(0, 0, 0)).mesh(ground);
        array<string> models = { "rock", "pine", "bush", "mushroom" };
        for (uint i = 0; i < models.length(); i++)
        {
            Entity@ e = Space::spawn(Vec3(0, 0, 0));
            e.model(Assets::model("shared:model/" + models[i] + ".glb"));
            kinds.insertLast(e);
        }
        @mushrooms = kinds[3];
        grow(1500);
    }

    // So many more of each, scattered round, turned and sized each their own way.
    void grow(uint count)
    {
        for (uint k = 0; k < kinds.length(); k++)
        {
            for (uint i = 0; i < count; i++)
            {
                float a = next() * 6.2832f, d = 4 + sqrt(next()) * 120;
                Vec3 at(cos(a) * d, 0, sin(a) * d);
                float s = sizes[k] * (0.6f + next() * 0.8f);
                Color tint = hsv(0.08f + next() * 0.12f, next() * 0.25f, 0.8f + next() * 0.2f);
                kinds[k].addCopy(at, Quat(Vec3(0, 1, 0), next() * 360), Vec3(s, s, s), tint);
                if (kinds[k] is mushrooms) bobbing.insertLast(Vec3(at.x, s, at.z));
                total++;
            }
        }
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept") && total < 60000) grow(1500);
        // The nearest mushrooms bob, each copy moved where it is.
        for (uint i = 0; i < bobbing.length() && i < 400; i++)
        {
            Vec3 b = bobbing[i];
            float s = b.y * (1 + 0.15f * sin(t * 3 + float(i)));
            mushrooms.setCopy(i, Vec3(b.x, 0, b.z), Quat(Vec3(0, 1, 0), float(i) * 37), Vec3(s, s, s));
        }
        float a = t * 0.05f;
        Space::camera(Vec3(cos(a) * 30, 9, sin(a) * 30), Vec3(cos(a + 0.6f) * 8, 2, sin(a + 0.6f) * 8));
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 640, 96, 12, Color(0, 0, 0, 0.45f));
        c.text(font, total + " copies of four entities, " + (Space::copiesAtOnce ? "each kind drawn at once" : "one after another here"), 40, 32);
        c.text(font, "Accept: 6000 more", 40, 72);
    }
}
