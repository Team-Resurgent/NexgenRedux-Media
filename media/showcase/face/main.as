// A face made of morph targets, named as capture apps name them (ARKit's 52), so any head with those shapes can be
// driven the same way. It lives on its own: it breathes, blinks, glances about and follows the pointer with its eyes.
// Then it plays expressions from its file, or moves its mouth with what the microphone hears, or wears a mood you mix.

class FaceScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ big = Assets::font("engine:freesans.sfn", 30);
    Entity@ head;
    array<string> heads = { "shared:model/head.glb" };
    uint which = 0;
    int mode = 0;            // 0 expressions, 1 your voice, 2 moods
    array<string> modes = { "Expressions from its file", "Talking with your voice", "A mood you mix" };
    array<string> moods = { "happy", "surprised", "angry", "sad" };
    array<float> mood(4);
    uint chosen = 0;
    bool hearing = false;

    // Life: when it next blinks, where its eyes rest, how its head sways.
    float blinkIn = 1.5f, blink = 0;
    Vec2 glance, glanceTo;
    float glanceIn = 0.8f;
    float sway = 0;
    // The voice: how open, how wide and how round, smoothed.
    float open = 0, wide = 0, round = 0;
    float zeros = 0, energy = 0;

    void onEnter()
    {
        // A head of your own beside it, if there is one: facecap, kept out of the repository, has the full 52.
        array<string>@ own = Assets::list("asset:model");
        for (uint i = 0; i < own.length(); i++)
            if (own[i].findFirst(".glb") > 0)
                heads.insertLast("asset:model/" + own[i]);

        Space::sky(Color(0.08f, 0.09f, 0.12f), Color(0.16f, 0.15f, 0.17f));
        Space::ambient(Color(0.34f, 0.36f, 0.42f), Color(0.18f, 0.15f, 0.14f));
        Space::sun(Vec3(-0.6f, 0.5f, 0.8f), Color(0.55f, 0.52f, 0.5f));
        // A portrait's lights: a warm key from one side, a cool rim from behind the other.
        Entity@ key = Space::spawn(Vec3(0.55f, 0.35f, 0.75f));
        key.face(Vec3(-0.55f, -0.35f, -0.75f));
        key.spotlight(Color(1.6f, 1.45f, 1.25f), 4, 40, 0.6f, true);
        Entity@ rim = Space::spawn(Vec3(-0.6f, 0.4f, -0.5f));
        rim.light(Color(0.5f, 0.7f, 1.1f), 2);
        place();
    }

    void onLeave()
    {
        Microphone::stop();
    }

    void place()
    {
        if (head !is null)
            head.destroy();
        @head = Space::spawn(Vec3(0, 0, 0));
        head.model(Assets::model(heads[which]));
    }

    void update(float dt)
    {
        if (Input::pressed("alternate") && heads.length() > 1)
        {
            which = (which + 1) % heads.length();
            place();
        }
        if (Input::pressed("accept"))
        {
            mode = (mode + 1) % 3;
            if (mode == 1)
                hearing = Microphone::listen();
            else
                Microphone::stop();
            head.unmorph();
        }
        if (head.morphs == 0)
            return;

        // What drives the face.
        // Its file's own animation: ours is "expressions"; facecap's is a captured performance.
        if (!head.animate("expressions"))
            head.animate("Key|Take 001|BaseLayer");
        if (mode == 0)
            head.animationSpeed = 1;
        else
        {
            // Held at its start, which is at rest, while script moves it.
            head.animationSpeed = 0;
            head.animationTime = 0;
            if (mode == 1)
                voice(dt);
            else
                moodMix(dt);
        }
        life(dt);
    }

    // The mouth from the microphone: loudness opens it; many crossings of zero (s, f, sh) spread it thin; few with
    // much energy (o, u) round it.
    void voice(float dt)
    {
        Samples@ s = Microphone::heard();
        if (s !is null && s.frames > 16)
        {
            float e = 0, z = 0, last = 0;
            for (uint i = 0; i < s.frames; i++)
            {
                float v = s.get(i);
                e += v * v;
                if ((v > 0) != (last > 0))
                    z += 1;
                last = v;
            }
            energy = sqrt(e / float(s.frames));
            zeros = z / float(s.frames) * float(s.rate);   // crossings a second
        }
        else if (!hearing)
        {
            // No microphone: babble, so it still shows.
            energy = max(0.0f, sin(App::time * 9) * sin(App::time * 2.3f)) * 0.12f;
            zeros = 1500 + 2500 * sin(App::time * 1.7f);
        }
        float loud = clamp((energy - 0.01f) * 9, 0, 1);
        float hiss = clamp((zeros - 2500) / 3000, 0, 1);
        float low = clamp((1200 - zeros) / 900, 0, 1);
        float k = clamp(dt * 18, 0, 1);
        open += (loud * (1 - 0.7f * hiss) - open) * k;
        wide += (loud * hiss - wide) * k;
        round += (loud * low - round) * k;
        head.morph("jawOpen", open * 0.8f);
        head.morph("mouthClose", 0);
        head.morph("mouthStretch_L", wide * 0.8f);
        head.morph("mouthStretch_R", wide * 0.8f);
        head.morph("mouthFunnel", round * 0.8f);
        head.morph("mouthPucker", round * 0.4f);
        head.morph("browInnerUp", open * 0.3f);
    }

    void moodMix(float dt)
    {
        if (Input::repeated("down"))
            chosen = (chosen + 1) % moods.length();
        if (Input::repeated("up"))
            chosen = (chosen + moods.length() - 1) % moods.length();
        if (abs(Input::move.x) > 0.2f)
            mood[chosen] = clamp(mood[chosen] + Input::move.x * dt * 1.5f, 0, 1);
        float h = mood[0], s = mood[1], a = mood[2], d = mood[3];
        head.morph("mouthSmile_L", h);
        head.morph("mouthSmile_R", h);
        head.morph("cheekSquint_L", h * 0.5f);
        head.morph("cheekSquint_R", h * 0.5f);
        head.morph("jawOpen", s * 0.5f);
        head.morph("eyeWide_L", s);
        head.morph("eyeWide_R", s);
        head.morph("browOuterUp_L", s);
        head.morph("browOuterUp_R", s);
        head.morph("browInnerUp", max(s, d * 0.9f));
        head.morph("browDown_L", a);
        head.morph("browDown_R", a);
        head.morph("noseSneer_L", a * 0.6f);
        head.morph("noseSneer_R", a * 0.6f);
        head.morph("eyeSquint_L", max(a, h) * 0.4f);
        head.morph("eyeSquint_R", max(a, h) * 0.4f);
        head.morph("mouthFrown_L", max(a * 0.5f, d * 0.8f));
        head.morph("mouthFrown_R", max(a * 0.5f, d * 0.8f));
    }

    // Blinks every few seconds, quickly; eyes that glance about, or follow the pointer; a head that breathes.
    void life(float dt)
    {
        blinkIn -= dt;
        if (blinkIn <= 0)
        {
            blink = 0.16f;
            blinkIn = 2 + random() * 3.5f;
        }
        float lid = blink > 0 ? sin((0.16f - blink) / 0.16f * 3.14159f) : 0;
        blink = max(0.0f, blink - dt);
        if (mode != 2 || lid > 0)
        {
            head.morph("eyeBlink_L", lid);
            head.morph("eyeBlink_R", lid);
        }

        glanceIn -= dt;
        if (glanceIn <= 0)
        {
            glanceTo = Vec2(random() * 2 - 1, random() * 1.4f - 0.7f) * 0.6f;
            glanceIn = 0.6f + random() * 2;
        }
        Vec2 want = glanceTo;
        if (Input::hasMouse)
            want = Vec2(clamp((Input::mouse.x - 640) / 500, -1, 1), clamp((Input::mouse.y - 330) / 300, -1, 1));
        glance += (want - glance) * clamp(dt * 14, 0, 1);
        // Its left is our right: looking to our right is out for the left eye and in for the right.
        head.morph("eyeLookOut_L", max(0.0f, glance.x));
        head.morph("eyeLookIn_R", max(0.0f, glance.x));
        head.morph("eyeLookIn_L", max(0.0f, -glance.x));
        head.morph("eyeLookOut_R", max(0.0f, -glance.x));
        head.morph("eyeLookUp_L", max(0.0f, -glance.y));
        head.morph("eyeLookUp_R", max(0.0f, -glance.y));
        head.morph("eyeLookDown_L", max(0.0f, glance.y));
        head.morph("eyeLookDown_R", max(0.0f, glance.y));

        // The head follows the eyes a little, and breathes.
        sway += dt;
        Vec3 angles(glance.y * 6 + sin(sway * 0.7f) * 1.5f, glance.x * 12 + sin(sway * 0.43f) * 3, sin(sway * 0.31f) * 2);
        head.orientation = Quat(angles);
        head.place = Vec3(0, sin(sway * 1.6f) * 0.002f, 0);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::camera(Vec3(0.05f, 0.03f, 0.62f), Vec3(0, -0.005f, 0), 30);
        Space::focus(0.6f, 0.08f, 6, 0.4f);
        Space::draw(c);
        c.roundRect(24, 22, 470, 46, 14, Color(0, 0, 0, 0.45f));
        c.text(big, modes[mode], 42, 28);
        if (mode == 1)
        {
            c.roundRect(24, 76, 470, 40, 14, Color(0, 0, 0, 0.45f));
            c.text(font, hearing ? "Talk, and it talks with you" : "No microphone: it babbles", 42, 84);
            c.roundRect(300, 90, 4 + 180 * clamp(energy * 8, 0, 1), 12, 4, Color(0.5f, 0.9f, 0.6f));
        }
        if (mode == 2)
        {
            c.roundRect(24, 76, 330, 30 * float(moods.length()) + 22, 14, Color(0, 0, 0, 0.45f));
            for (uint i = 0; i < moods.length(); i++)
            {
                float y = 88 + 30 * float(i);
                Color tint = i == chosen ? Color(1, 0.85f, 0.4f) : Color(0.9f, 0.9f, 0.9f);
                c.text(font, moods[i], 44, y - 4, tint);
                c.roundRect(150, y + 4, 180, 10, 4, Color(1, 1, 1, 0.15f));
                c.roundRect(150, y + 4, 4 + 176 * mood[i], 10, 4, tint);
            }
        }
        c.roundRect(20, 660, c.width - 40, 42, 12, Color(0, 0, 0, 0.45f));
        string help = "Accept: what drives it   Its eyes follow the pointer";
        if (mode == 2)
            help += "   Up, down, left, right: the mood";
        if (heads.length() > 1)
            help += "   Alternate: another head";
        c.text(font, help, 40, 668);
    }
}
