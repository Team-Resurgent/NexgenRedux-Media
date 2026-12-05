// An open ocean: waves of every length a wind makes, worked out together each frame (a Tessendorf spectrum through an
// FFT, on the CPU, so it is the same everywhere), crests sharpened by pushing the surface along, and foam where they
// fold over. Boats ride it: each asks the water's height at its bow, stern and sides, and sits and tips to match.

class OceanScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 26);
    Font@ big = Assets::font("engine:freesans.sfn", 54);
    array<float> winds = { 6, 11, 17 };
    array<float> chop = { 0.7f, 1.1f, 1.6f };   // a stronger wind's crests sharper, so more of them break
    array<string> names = { "A breeze", "A fresh wind", "A gale" };
    uint wind = 1;
    float shownFor = 0, turn = 0.4f, lift = 1.2f;   // the camera higher in a stronger wind, rising and falling to it
    array<Entity@> boats;
    array<float> headings, speeds;

    void onEnter()
    {
        Space::water(0, Color(0.06f, 0.22f, 0.32f, 1));
        Space::waterColors(Color(0.1f, 0.3f, 0.38f, 1), Color(0.03f, 0.13f, 0.2f, 1));
        Space::farthest(900);
        Space::shadows(0.5f, 60);
        Space::sky(Color(0.32f, 0.46f, 0.7f), Color(0.95f, 0.78f, 0.6f));
        Space::fog(Color(0.86f, 0.78f, 0.7f), 250, 900);
        Space::sun(Vec3(-0.4f, 0.28f, -0.9f), Color(1.25f, 1.0f, 0.78f));
        Space::ambient(Color(0.42f, 0.48f, 0.6f), Color(0.12f, 0.16f, 0.2f));
        Model@ boat = Assets::model("shared:model/boat.glb");
        for (uint i = 0; i < 5; i++)
        {
            float a = i * 1.26f;
            Entity@ e = Space::spawn(Vec3(sin(a) * (14 + i * 9), 0, cos(a) * (14 + i * 9)));
            e.model(boat);
            boats.insertLast(e);
            headings.insertLast(a * 57.3f + 70);
            speeds.insertLast(1.2f + i * 0.35f);
        }
        use(1);
    }

    void use(uint n)
    {
        wind = n;
        shownFor = 0;
        Space::waterOcean(winds[n], 25, chop[n]);
        Space::waterFoam(0, 1.5f);
        Space::wind = Vec3(sin(0.44f), 0, cos(0.44f)) * winds[n] * 0.3f;
    }

    // Sits a boat on the water: as high as the water under it, tipped as the line from stern to bow and from side to
    // side are.
    void ride(Entity@ e, float heading, float dt)
    {
        Vec3 ahead(sin(heading / 57.3f), 0, cos(heading / 57.3f));
        Vec3 across(ahead.z, 0, -ahead.x);
        Vec3 at = e.place;
        at += ahead * dt * speeds[boats.findByRef(e)];
        float bow = Space::waterHeight(at.x + ahead.x * 2.4f, at.z + ahead.z * 2.4f);
        float stern = Space::waterHeight(at.x - ahead.x * 2.4f, at.z - ahead.z * 2.4f);
        float port = Space::waterHeight(at.x - across.x, at.z - across.z);
        float starboard = Space::waterHeight(at.x + across.x, at.z + across.z);
        Vec3 along = ahead * 4.8f + Vec3(0, bow - stern, 0);
        Vec3 side = across * 2 + Vec3(0, starboard - port, 0);
        Vec3 up = along.cross(side).normalized();
        // Settled toward where the water puts it, as a boat's weight is slow to follow.
        float y = (bow + stern + port + starboard) * 0.25f + 0.08f;
        at.y += (y - at.y) * min(1.0f, dt * 6);
        e.place = at;
        e.orientation = e.orientation.slerp(lookRotation(along.normalized(), up), min(1.0f, dt * 5));
    }

    void update(float dt)
    {
        shownFor += dt;
        if (Input::pressed("right") || (shownFor > 5.5f && !Input::usingPad && !Input::hasMouse))
            use((wind + 1) % winds.length());
        else if (Input::pressed("left"))
            use((wind + winds.length() - 1) % winds.length());
        for (uint i = 0; i < boats.length(); i++)
        {
            headings[i] += dt * 2.5f;
            ride(boats[i], headings[i], dt);
        }
        // Round the nearest boat, low over the waves.
        turn += dt * 0.12f;
        Vec3 middle = boats[0].place;
        Vec3 eye = middle + Vec3(sin(turn) * 16, 0, cos(turn) * 16);
        lift += (wind * 1.2f - lift) * min(1.0f, dt * 2.5f);
        eye.y = max(Space::waterHeight(eye.x, eye.z), 0) + 3.5f + lift;
        Space::camera(eye, middle + Vec3(0, 1.5f, 0), 60);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.bloom(0.25f, 0.85f);
        float a = clamp(shownFor * 3, 0, 1) * clamp((5.3f - shownFor) * 2 + 1, 0.35f, 1);
        c.text(big, names[wind], 60, 40, Color(1, 1, 1, a));
        c.text(font, int(winds[wind]) + " metres a second.   " + (Input::usingPad ? "Left and right: another" : "Left and right: another wind"), 62, 104, Color(0.85f, 0.9f, 1, 0.8f * a));
    }
}
