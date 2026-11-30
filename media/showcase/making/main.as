// Things made and changed as a game goes. An island from a picture of heights the script draws, its pixels softened;
// a flag whose vertices move where they are each frame; a robot whose animation is set to a moment by hand, not
// played; and, with Accept, a sound made, kept as a WAV, read back and played.

class MakingScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Pixels@ heights;
    Mesh@ cloth = Mesh();
    array<Vec3> flat;
    Entity@ robot;
    string said = "Accept: a sound, kept as a WAV and played back";
    float t = 0;

    void onEnter()
    {
        // The heights, drawn: dark sea, bright hills, a ridge, then softened so the slopes are smooth.
        @heights = Pixels(128, 128, Color(0, 0, 0));
        heights.circle(64, 64, 42, Color(0.3f, 0.3f, 0.3f));
        heights.circle(52, 56, 20, Color(0.75f, 0.75f, 0.75f, 0.8f));
        heights.circle(80, 76, 12, Color(1, 1, 1, 0.7f));
        heights.line(40, 88, 92, 40, Color(0.6f, 0.6f, 0.6f, 0.6f), 6);
        heights.rect(58, 58, 12, 12, Color(0.35f, 0.35f, 0.35f));   // a flat place for the flag
        heights.blur(5);
        Space::landFrom(heights, 1, 14);
        Space::landColors(Color(0.8f, 0.73f, 0.52f), Color(0.36f, 0.53f, 0.24f), Color(0.55f, 0.53f, 0.48f), Color(0.45f, 0.4f, 0.35f), 2.6f, 9);
        Space::water(1.8f, Color(0.16f, 0.42f, 0.55f, 0.78f));
        Space::sky(Color(0.32f, 0.52f, 0.82f), Color(0.8f, 0.85f, 0.9f));
        Space::sun(Vec3(0.5f, 0.6f, 0.3f), Color(1, 0.95f, 0.85f));
        Space::shadows(0.6f, 40);

        // The flag: a plane stood up, its vertices remembered, to be waved.
        float ground = Space::height(0, 0);
        cloth.plane(3, 2, 14, Color(1, 0.3f, 0.32f));
        for (uint i = 0; i < cloth.vertices; i++)
            flat.insertLast(cloth.place(i));
        Entity@ flag = Space::spawn(Vec3(0, ground, 0));
        flag.mesh(cloth);
        flag.twoSided = true;
        Mesh@ pole = Mesh();
        pole.cylinder(Vec3(), 5, 0.06f, 0.05f, Color(0.4f, 0.32f, 0.25f));
        Space::spawn(Vec3(0, ground, 0)).mesh(pole);

        @robot = Space::spawn(Vec3(-3, Space::height(-3, 1), 1));
        robot.model(Assets::model("shared:model/robot.glb"));
        robot.face(Vec3(1, 0, 0.4f));
    }

    void update(float dt)
    {
        t += dt;
        // The flag's cloth, moved where it is: further from the pole, the more it waves.
        for (uint i = 0; i < flat.length(); i++)
        {
            float along = flat[i].x + 1.5f;
            float wave = sin(along * 2.2f - t * 5) * 0.22f * along + sin(along * 1.3f - t * 3 + flat[i].z) * 0.08f * along;
            cloth.setPlace(i, Vec3(along, 4 + flat[i].z * 0.5f - along * 0.08f, wave));
        }
        cloth.smooth();

        // The robot, not played but set: its wave, swung back and forth by hand.
        if (robot.animationLength == 0)
        {
            robot.animate("wave");
            robot.animationSpeed = 0;
        }
        robot.animationTime = (sin(t * 0.8f) * 0.5f + 0.5f) * robot.animationLength;

        if (Input::pressed("accept"))
            keepASound();

        float c = t * 0.1f;
        Space::camera(Vec3(sin(c) * 16, Space::height(0, 0) + 9, cos(c) * 16), Vec3(-1, Space::height(0, 0) + 2, 0));
    }

    // A rising chirp, made one sample at a time, saved as a WAV, read back and played.
    void keepASound()
    {
        Samples s(14400, 48000, 1);
        for (uint i = 0; i < s.frames; i++)
        {
            float f = float(i) / float(s.frames);
            s.set(i, sin(f * f * 3000) * (1 - f) * 0.5f);
        }
        if (!s.save("saved:chirp.wav"))
        {
            said = "It couldn't be kept";
            return;
        }
        Samples@ back = Assets::samples("saved:chirp.wav");
        if (back !is null)
        {
            back.play(0.8f);
            said = "Kept as saved:chirp.wav, " + s.wav().length() + " bytes, read back and played";
        }
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 880, 96, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Land from the picture of heights; a flag's vertices moved; a robot posed by hand", 40, 32);
        c.text(font, said, 40, 72);
        c.roundRect(20, 136, 168, 196, 12, Color(0, 0, 0, 0.45f));
        c.image(heights.texture, 34, 150, 140, 140);
        c.text(font, "heights", 66, 296);
    }
}
