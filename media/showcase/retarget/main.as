// Retargeting: the wooden mannequin has no animations of its own, and bones named and turned another way than the
// robot's (Mixamo's names, each along its limb). It borrows every one of the robot's, fitted to its own bones by what
// part of a body each is, and plays them beside it. A model dropped on the window borrows them too.

class RetargetScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ robot = Assets::model("shared:model/robot.glb");
    Model@ wood = Assets::model("shared:model/mannequin.glb");
    Model@ theirs;
    Entity@ left;
    Entity@ right;
    array<string> names;
    int showing = 0;
    bool borrowed = false;
    bool together = true;
    string said = "";

    void onEnter()
    {
        Mesh@ floor = Mesh();
        for (int z = -6; z < 6; z++)
            for (int x = -8; x < 8; x++)
            {
                float a = float(x) * 2, b = float(z) * 2;
                floor.quad(Vec3(a, 0, b + 2), Vec3(a + 2, 0, b + 2), Vec3(a + 2, 0, b), Vec3(a, 0, b), (x + z) % 2 == 0 ? Color(0.42f, 0.4f, 0.37f) : Color(0.36f, 0.34f, 0.31f));
            }
        Space::spawn(Vec3(0, 0, 0)).mesh(floor);
        Space::ground(0);
        Space::sky(Color(0.3f, 0.42f, 0.62f), Color(0.85f, 0.82f, 0.78f));
        Space::fog(Color(0.85f, 0.82f, 0.78f), 18, 45);
        Space::sun(Vec3(0.4f, 0.9f, 0.6f), Color(1, 0.94f, 0.84f));
        Space::shadows(0.65f, 10);
        @left = Space::spawn(Vec3(-1.1f, 0, 0));
        left.model(robot);
        @right = Space::spawn(Vec3(1.1f, 0, 0));
        right.model(wood);
    }

    void update(float dt)
    {
        // Once both have arrived, the mannequin takes the robot's. Its elbows and knees are bones the robot doesn't
        // have by those names (its "hand" bends at the elbow and its "foot" at the knee), so those few are said.
        if (!borrowed && robot.ready && wood.ready)
        {
            borrowed = true;
            if (wood.animations == 0)
                wood.borrow(robot, "", "", array<string> = { "mixamorig:LeftForeArm=hand.l", "mixamorig:RightForeArm=hand.r",
                                                                 "mixamorig:LeftLeg=foot.l", "mixamorig:RightLeg=foot.r" });
            for (uint i = 0; i < robot.animations; i++)
                if (robot.animation(i) != "stride")
                    names.insertLast(robot.animation(i));
            said = wood.animations + " animations borrowed";
            play();
        }
        array<string>@ files = Assets::dropped();
        for (uint i = 0; i < files.length(); i++)
        {
            string f = files[i];
            string end = f.length() > 4 ? f.substr(f.length() - 4) : "";
            if (end == ".glb" || end == "gltf" || end == ".fbx")
            {
                @theirs = Assets::model(f);
                said = "Waiting for " + f;
            }
        }
        if (theirs !is null && theirs.ready)
        {
            uint got = theirs.borrow(robot);
            said = got > 0 ? got + " animations borrowed by your model" : "Too few of your model's bones are a body's";
            if (got > 0 || theirs.animations > 0)
            {
                right.model(theirs);
                // As high as the robot, whatever its units.
                float tall = theirs.high.y - theirs.low.y;
                right.size = Vec3(1, 1, 1) * (tall > 0 ? 1.8f / tall : 1);
            }
            @theirs = null;
            play();
        }
        if (names.length() == 0)
            return;
        int was = showing;
        if (Input::pressed("right"))
            showing = (showing + 1) % names.length();
        if (Input::pressed("left"))
            showing = (showing + names.length() - 1) % names.length();
        if (showing != was)
            play();
        if (Input::pressed("accept"))
        {
            together = !together;
            play();
        }
    }

    void play()
    {
        if (names.length() == 0)
            return;
        left.animate(names[showing]);
        right.animate(names[showing]);
        // Side by side in step, or the mannequin half a beat behind.
        if (!together)
            right.animationPhase = 0.5f;
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        float narrower = max(0.0f, 16.0f / 9 - c.width / c.height);
        Space::camera(Vec3(0, 1.9f, 5.2f + narrower * 5), Vec3(0, 0.95f, 0), 45);
        Space::draw(c);
        Vec2 p;
        if (Space::toScreen(left.worldPlace + Vec3(0, 2.05f, 0), p))
            label(c, "its own", p);
        if (Space::toScreen(right.worldPlace + Vec3(0, 2.05f, 0), p))
            label(c, "borrowed", p);
        c.roundRect(24, 22, 420, 70, 16, Color(0, 0, 0, 0.45f));
        c.text(font, names.length() > 0 ? "\"" + names[showing] + "\"" : "Loading", 44, 30);
        c.text(font, said, 44, 58);
        c.roundRect(20, 660, c.width - 40, 42, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Left, right: another animation   Accept: " + (together ? "half a beat apart" : "in step") + "   Drop a model to give it them too", 40, 668);
    }

    void label(Canvas@ c, const string &in text, const Vec2 &in at)
    {
        float w = font.measure(text).x;
        c.roundRect(at.x - w / 2 - 10, at.y - 30, w + 20, 32, 10, Color(0, 0, 0, 0.45f));
        c.text(font, text, at.x - w / 2, at.y - 27);
    }
}
