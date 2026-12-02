// Ray tracing, where the GPU can (Vulkan with ray queries, Direct3D 12 with DXR 1.1): a stage at dusk with a polished floor,
// a chrome ball, a gold ring turning, copper and glass-smooth blocks and two dancers. Every light casts its own sharp
// shadow, the sun's comes from what is out of view as well, and everything smooth shows what is really round it: the
// ball shows the dancers and the orbs, the floor shows all of it. Accept turns the rays off and on, to see the
// difference; Up and Down the reflections alone.

class RaysScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ big = Assets::font("engine:freesans.sfn", 34);
    Model@ robot = Assets::model("shared:model/robot.glb");
    Entity@ ring;
    Entity@ ball;
    array<Entity@> orbs;
    array<Entity@> blocks;
    float t = 0;

    void onEnter()
    {
        // Dusk: a warm low sun, a deep sky that the smooth things show.
        Space::sky(Color(0.05f, 0.08f, 0.22f), Color(0.9f, 0.45f, 0.22f));
        Space::sun(Vec3(-0.75f, 0.32f, 0.45f), Color(1.4f, 0.9f, 0.55f));
        Space::ambient(Color(0.12f, 0.13f, 0.2f), Color(0.05f, 0.04f, 0.04f));
        Space::shadows(1, 40);
        Space::hdr = true;
        Space::exposure = 1.1f;
        Space::hdrBloom(0.5f, 1, 1.1f);
        Space::rayTracing = true;
        Space::rayReflections = true;

        // A floor like polished stone: smooth enough to show everything above it, and lit, so that every light's
        // pool and every shadow shows on it too.
        Mesh@ floor = Mesh();
        floor.plane(80, 80, 10, Color(0.5f, 0.52f, 0.6f));
        Entity@ water = Space::spawn(Vec3());
        water.mesh(floor);
        water.material(0.55f, 0.1f);

        // A chrome ball.
        @ball = Space::spawn(Vec3(0, 1.5f, 0));
        ball.shape(SolidSphere, Color(0.95f, 0.95f, 0.97f));
        ball.size = Vec3(2.6f, 2.6f, 2.6f);
        ball.material(1, 0.02f);

        // A gold ring, standing, turning round the ball.
        @ring = Space::spawn(Vec3(0, 1.5f, 0));
        ring.shape(SolidTorus, Color(1.0f, 0.76f, 0.33f));
        ring.size = Vec3(4.2f, 4.2f, 4.2f);
        ring.material(1, 0.18f);

        // Blocks round the edge: copper, and smooth red and white lacquer.
        array<Color> looks = { Color(0.95f, 0.55f, 0.35f), Color(0.8f, 0.08f, 0.08f), Color(0.92f, 0.92f, 0.9f) };
        array<float> metals = { 1, 0, 0 };
        for (int i = 0; i < 9; i++)
        {
            float a = float(i) * 0.698f;
            float tall = 1.6f + float(i % 2) * 1.4f;
            Entity@ b = Space::spawn(Vec3(cos(a) * 12, tall * 0.5f, sin(a) * 12));
            b.shape(SolidBox, looks[i % 3]);
            b.size = Vec3(1.6f, tall, 1.6f);
            b.orientation = Quat(Vec3(0, 1, 0), float(i) * 23);
            b.material(metals[i % 3], i % 3 == 0 ? 0.25f : 0.08f);
            blocks.insertLast(b);
        }

        // Two dancers, whose every move shows in the ball and the floor.
        for (int i = 0; i < 2; i++)
        {
            Entity@ r = Space::spawn(Vec3(i == 0 ? -3.4f : 3.4f, 0, 3.0f));
            r.model(robot);
            r.animate("dance");
            r.orientation = Quat(Vec3(0, 1, 0), i == 0 ? 30 : -30);
        }

        // Orbs of coloured light, each casting a shadow of its own.
        array<Color> colors = { Color(4, 1.2f, 0.4f), Color(0.4f, 1.6f, 5), Color(3.6f, 0.5f, 3), Color(0.8f, 4, 1.2f) };
        for (int i = 0; i < 4; i++)
        {
            Entity@ orb = Space::spawn(Vec3(0, 1, 0));
            orb.shape(SolidSphere, colors[i]);
            orb.size = Vec3(0.45f, 0.45f, 0.45f);
            orb.glowing = 1;
            orb.light(Color(colors[i].r * 0.5f, colors[i].g * 0.5f, colors[i].b * 0.5f), 12);
            orbs.insertLast(orb);
        }
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
            Space::rayTracing = !Space::rayTracing;
        if (Input::pressed("up") || Input::pressed("down"))
            Space::rayReflections = !Space::rayReflections;
        ring.orientation = Quat(Vec3(0, 1, 0), t * 25) * Quat(Vec3(1, 0, 0), 70 + sin(t * 0.7f) * 15);
        for (uint i = 0; i < orbs.length(); i++)
        {
            float a = float(i) * 1.571f + t * 0.45f;
            float r = 6.4f + sin(t * 0.8f + float(i)) * 1.2f;
            orbs[i].place = Vec3(cos(a) * r, 1.1f + sin(t * 1.4f + float(i) * 2) * 0.6f, sin(a) * r);
        }
        for (uint i = 0; i < blocks.length(); i++)
            blocks[i].orientation = Quat(Vec3(0, 1, 0), float(i) * 23 + t * 6);
        float c = t * 0.07f + 0.6f;
        Space::camera(Vec3(sin(c) * 10.5f, 4.6f + sin(t * 0.13f) * 1.2f, cos(c) * 10.5f), Vec3(0, 1.3f, 0));
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 980, 136, 12, Color(0, 0, 0, 0.5f));
        string how;
        if (!Space::canTrace)
            how = "This GPU can't trace rays: shadow maps and the sky, as before. Rays need Vulkan or Direct3D 12.";
        else if (Space::traced)
            how = Space::rayReflections ? "Ray traced: every light's shadow, and real reflections" : "Ray traced: every light's shadow; reflections of the sky only";
        else
            how = "Rasterised: shadow maps for the sun, one spotlight and one lantern; the sky in what shines";
        c.text(big, "Ray Tracing", 40, 30);
        c.text(font, how, 40, 76);
        string keys = Space::canTrace ? "Accept: rays " + (Space::rayTracing ? "off" : "on") + "    Up, down: reflections " + (Space::rayReflections ? "off" : "on") : "Choose Vulkan or Direct3D 12: --gpu, or the gpu setting";
        c.text(font, keys + "    " + App::gpu + "  " + formatInt(int(App::fps + 0.5f)) + " fps", 40, 112);
    }
}
