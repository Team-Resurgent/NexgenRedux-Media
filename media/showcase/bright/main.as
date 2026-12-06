// Light brighter than white. Glowing balls many times brighter than their colours spill light and roll off softly
// toward white instead of being cut off flat; with Alternate, the same drawn the old way to compare. And particles
// kept and moved on the GPU: fireflies swirling round, mist low down, and with Accept, a hundred thousand sparks.
// With Fire, on a display in HDR, the screen is sent as HDR10: the balls shine brighter than white itself.

class BrightScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    array<Entity@> orbs;
    Entity@ swarm;
    float t = 0;

    void onEnter()
    {
        Scene::load("asset:scene.json");
        Space::sky(Color(0.01f, 0.015f, 0.04f), Color(0.04f, 0.05f, 0.1f));
        Space::sun(Vec3(0.3f, 0.8f, 0.2f), Color(0.08f, 0.09f, 0.14f));
        Space::ambient(Color(0.05f, 0.06f, 0.1f), Color(0.03f, 0.03f, 0.04f));
        Space::hdr = true;
        Space::exposure = 1.2f;
        Space::hdrBloom(0.6f, 1, 1.2f);

        Mesh@ floor = Mesh();
        floor.plane(80, 80, 20, Color(0.3f, 0.3f, 0.34f));
        Space::spawn(Vec3()).mesh(floor);
        // Balls of light: their colours far beyond white, glowing by themselves, lighting what is round them.
        array<Color> colors = { Color(6, 2.4f, 0.8f), Color(0.8f, 2.8f, 6), Color(5, 0.8f, 3.6f), Color(2, 6, 1.2f) };
        for (int i = 0; i < 4; i++)
        {
            float a = float(i) * 1.571f;
            Entity@ orb = Space::spawn(Vec3(cos(a) * 5, 1.2f, sin(a) * 5));
            orb.shape(SolidSphere, colors[i]);
            orb.size = Vec3(0.7f, 0.7f, 0.7f);
            orb.glowing = 1;
            orb.light(Color(colors[i].r * 0.4f, colors[i].g * 0.4f, colors[i].b * 0.4f), 8);
            orbs.insertLast(orb);
        }
        @swarm = Space::spawn(Vec3(0, 2.5f, 0));
        swarm.emit("fireflies", 12000);
        Entity@ low = Space::spawn(Vec3(0, 0.2f, 0));
        low.emit("mist", 400);
    }

    void update(float dt)
    {
        t += dt;
        for (uint i = 0; i < orbs.length(); i++)
        {
            float a = float(i) * 1.571f + t * 0.3f;
            orbs[i].place = Vec3(cos(a) * 5, 1.2f + sin(t * 1.3f + float(i)) * 0.4f, sin(a) * 5);
        }
        if (Input::pressed("accept"))
            Space::burst("sparks", Vec3(0, 3, 0), 100000);
        if (Input::pressed("alternate"))
            Space::hdr = !Space::hdr;
        if (Input::pressed("fire"))
            Window::hdr10 = !Window::hdr10;
        float c = t * 0.08f;
        Space::camera(Vec3(sin(c) * 14, 5, cos(c) * 14), Vec3(0, 1.8f, 0));
    }

    void onLeave()
    {
        Window::hdr10 = false;
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 900, 136, 12, Color(0, 0, 0, 0.45f));
        string how = !Space::floatPictures ? "This GPU has no float pictures: drawn as before, particles on the CPU" :
                     Space::hdr ? "Light brighter than white, brought back softly; particles on the GPU" : "The old way: cut off at white";
        c.text(font, how, 40, 32);
        c.text(font, "Accept: a hundred thousand sparks" + (!Space::floatPictures ? "" : "    Alternate: " + (Space::hdr ? "the old way" : "brighter than white")), 40, 72);
        string hdr10 = Window::hdr10 ? "HDR10: white " + int(Window::paperWhite) + " nits, the brightest " + int(Window::peakBrightness) + "    Fire: off"
                     : Window::canHdr10 ? "Fire: HDR10, up to " + int(Window::peakBrightness) + " nits" : "This display isn't in HDR";
        c.text(font, hdr10, 40, 112);
    }
}
