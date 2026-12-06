// A cutscene: keys on a timeline for the camera, two actors, words under the picture, sounds, fades, black bars and a
// mark the game hears. The robot walks up and waves; the mannequin, its moves borrowed from the robot, answers; they
// dance. The timeline can be shown, and the scene scrubbed through it, its actors' animations too.

#include "engine:cutscene.as"

class CutsceneScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 24);
    Font@ small = Assets::font("engine:freesans.sfn", 17);
    Model@ robotModel = Assets::model("shared:model/robot.glb");
    Model@ woodModel = Assets::model("shared:model/mannequin.glb");
    Entity@ robo;
    Entity@ woody;
    Cutscene scene;
    bool started = false;
    bool showTimeline = false;
    float waited = 0;
    string lastMark = "";
    array<string> rows = { "Camera", "Robo", "Woody", "Words", "Sounds, marks", "Fade, bars" };
    float left = 150, top = 452, rowHeight = 30;

    void onEnter()
    {
        Mesh@ floor = Mesh();
        for (int z = -8; z < 8; z++)
            for (int x = -10; x < 10; x++)
            {
                float a = float(x) * 2, b = float(z) * 2;
                floor.quad(Vec3(a, 0, b + 2), Vec3(a + 2, 0, b + 2), Vec3(a + 2, 0, b), Vec3(a, 0, b), (x + z) % 2 == 0 ? Color(0.4f, 0.43f, 0.38f) : Color(0.34f, 0.37f, 0.33f));
            }
        Space::spawn(Vec3(0, 0, 0)).mesh(floor);
        Space::ground(0);
        sky(false);
        Space::shadows(0.7f, 14);
        Entity@ fire = Space::spawn(Vec3(0, 0, -2.2f));
        fire.model(Assets::model("shared:model/campfire.glb"));
        fire.light(Color(1, 0.6f, 0.3f), 6);
        for (int i = 0; i < 5; i++)
        {
            Entity@ tree = Space::spawn(Vec3(-7 + float(i) * 3.4f, 0, -6 - float(i % 2) * 1.5f));
            tree.model(Assets::model(i % 2 == 0 ? "shared:model/pine.glb" : "shared:model/oak.glb"));
        }
        @robo = Space::spawn(Vec3(-5, 0, 1.5f));
        robo.model(robotModel);
        @woody = Space::spawn(Vec3(1.2f, 0, 0));
        woody.model(woodModel);
        build();
    }

    void sky(bool dancing)
    {
        if (dancing)
        {
            Space::sky(Color(0.18f, 0.12f, 0.35f), Color(0.85f, 0.45f, 0.4f));
            Space::sun(Vec3(-0.6f, 0.5f, 0.4f), Color(1, 0.6f, 0.55f));
        }
        else
        {
            Space::sky(Color(0.28f, 0.42f, 0.66f), Color(0.86f, 0.84f, 0.8f));
            Space::sun(Vec3(0.4f, 0.9f, 0.6f), Color(1, 0.94f, 0.84f));
        }
    }

    void build()
    {
        scene.actor("Robo", robo);
        scene.actor("Woody", woody);
        // In from black, and the bars come in; out again at the end.
        scene.fade(0, 0, Color(0, 0, 0, 1));
        scene.fade(0.2f, 1.2f, Color(0, 0, 0, 0));
        scene.bars(0, 1, 1);
        scene.bars(13.4f, 1, 0);
        scene.fade(13.8f, 1.2f, Color(0, 0, 0, 1));
        // The camera: a long shot following the walk, cuts between them as they talk, then round them as they dance.
        scene.camera(0, Vec3(-7, 2.4f, 7), Vec3(-3.5f, 1, 0), 50);
        scene.camera(3, Vec3(-1.5f, 2, 6), Vec3(-0.6f, 1, 0), 50);
        scene.camera(3.4f, Vec3(2.7f, 1.75f, 1.5f), Vec3(-1.2f, 1.25f, 0), 38, "cut");
        scene.camera(6.1f, Vec3(2.35f, 1.7f, 1.05f), Vec3(-1.2f, 1.25f, 0), 38, "line");
        scene.camera(6.2f, Vec3(-3.4f, 1.85f, 2.3f), Vec3(1.2f, 1.2f, 0), 34, "cut");
        scene.camera(8.9f, Vec3(-3.0f, 1.8f, 1.8f), Vec3(1.2f, 1.2f, 0), 34, "line");
        scene.camera(9, Vec3(0, 2.2f, 6.5f), Vec3(0, 1, 0), 50, "cut");
        scene.camera(11, Vec3(4.5f, 2.6f, 4.5f), Vec3(0, 1, 0), 50);
        scene.camera(13, Vec3(5.5f, 3, -1), Vec3(0, 1, 0), 50);
        scene.camera(15, Vec3(4, 3.6f, -4.5f), Vec3(0, 1.2f, 0), 50);
        // Robo walks up, waves, and dances.
        scene.move(0, "Robo", Vec3(-5, 0, 1.6f), 70);
        scene.move(3, "Robo", Vec3(-1.2f, 0, 0), 90, "ease");
        scene.animate(0, "Robo", "walk");
        scene.animate(3, "Robo", "idle", true, 0.3f);
        scene.animate(3.5f, "Robo", "wave", false);
        scene.animate(5.2f, "Robo", "idle", true, 0.4f);
        scene.animate(9, "Robo", "dance");
        // Woody waits, waves back, and dances too: all of it the robot's, borrowed.
        scene.move(0, "Woody", Vec3(1.2f, 0, 0), -90);
        scene.animate(0, "Woody", "idle");
        scene.animate(6.3f, "Woody", "wave", false);
        scene.animate(8, "Woody", "idle", true, 0.4f);
        scene.animate(9.1f, "Woody", "dance");
        scene.say(3.5f, 2.4f, "Robo", "Hello! Nice joints.");
        scene.say(6.3f, 2.4f, "Woody", "Thanks. I borrowed your moves.");
        scene.say(9.2f, 2.2f, "Robo", "Then let's dance.");
        scene.sound(3.5f, "shared:sound/bell.wav", 0.5f);
        scene.sound(6.3f, "shared:sound/pop.wav", 0.7f);
        scene.sound(9, "shared:sound/win.wav", 0.6f);
        scene.mark(9, "dance");
        scene.mark(15, "end");
        @scene.heard = CutsceneHeard(this.onMark);
    }

    void onMark(const string &in mark)
    {
        lastMark = mark;
        sky(mark == "dance");
    }

    void update(float dt)
    {
        if (!started)
        {
            if (!robotModel.ready || !woodModel.ready)
                return;
            if (woodModel.animations == 0)
                woodModel.borrow(robotModel, "", "", array<string> = { "mixamorig:LeftForeArm=hand.l", "mixamorig:RightForeArm=hand.r",
                                                                     "mixamorig:LeftLeg=foot.l", "mixamorig:RightLeg=foot.r" });
            started = true;
            scene.play();
        }
        if (Input::pressed("alternate"))
            showTimeline = !showTimeline;
        if (Input::pressed("accept"))
        {
            if (scene.playing)
                scene.stop();
            else
                scene.play(scene.ended ? 0 : scene.time);
        }
        if (Input::pressed("fire"))
            scene.skip();
        // Scrubbed with the stick while it waits, or by the mouse along the timeline.
        if (!scene.playing && abs(Input::move.x) > 0.2f)
            seek(scene.time + Input::move.x * 3 * dt);
        if (showTimeline && Input::hasMouse && Input::mouseDown(0))
        {
            Vec2 m = Input::mouse;
            if (m.y > top - 24 && m.y < top + rowHeight * rows.length() && m.x > left - 10)
            {
                scene.stop();
                seek((m.x - left) / pixelsPerSecond());
            }
        }
        scene.update(dt);
        // Over again a little after it ends, unless it is being looked at.
        if (scene.ended && !showTimeline)
        {
            waited += dt;
            if (waited > 1.5f)
            {
                waited = 0;
                sky(false);
                scene.play();
            }
        }
    }

    void seek(float t)
    {
        scene.seek(t);
        sky(scene.time >= 9);
    }

    float screenWidth = 1280;
    float pixelsPerSecond() { return (screenWidth - left - 40) / max(1.0f, scene.length); }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        screenWidth = c.width;
        if (!started)
        {
            c.rect(0, 0, c.width, c.height, Color(0, 0, 0));
            return;
        }
        Space::draw(c);
        scene.draw(c, font);
        if (showTimeline)
            timeline(c);
        c.text(small, (scene.playing ? "Accept: pause" : "Accept: play") + "   Alternate: " + (showTimeline ? "hide" : "show") + " the timeline   Fire: skip"
            + (scene.playing ? "" : "   Left, right: scrub"), 24, 12, Color(1, 1, 1, 0.8f));
    }

    void timeline(Canvas@ c)
    {
        float w = c.width;
        float pps = pixelsPerSecond();
        c.roundRect(16, top - 40, w - 32, rowHeight * rows.length() + 52, 12, Color(0.05f, 0.06f, 0.09f, 0.86f));
        // Seconds along the top.
        for (int s = 0; s <= int(scene.length); s++)
        {
            float x = left + float(s) * pps;
            c.line(x, top - 8, x, top + rowHeight * rows.length(), 1, Color(1, 1, 1, 0.08f));
            c.text(small, "" + s, x - 4, top - 34, Color(1, 1, 1, 0.5f));
        }
        for (uint r = 0; r < rows.length(); r++)
        {
            float y = top + float(r) * rowHeight;
            if (r % 2 == 0)
                c.rect(24, y, w - 48, rowHeight, Color(1, 1, 1, 0.04f));
            c.text(small, rows[r], 32, y + 5, Color(1, 1, 1, 0.75f));
        }
        for (uint i = 0; i < scene.keys.length(); i++)
        {
            CutKey@ k = scene.keys[i];
            int row = k.kind == "camera" ? 0 : k.actor == "Robo" ? 1 : k.actor == "Woody" ? 2 : k.kind == "say" ? 3 : k.kind == "sound" || k.kind == "mark" ? 4 : 5;
            float x = left + k.at * pps, y = top + float(row) * rowHeight + rowHeight / 2;
            Color tint = k.kind == "camera" ? Color(0.45f, 0.75f, 1) : k.kind == "move" ? Color(1, 0.62f, 0.25f) : k.kind == "animate" ? Color(0.55f, 0.9f, 0.5f)
                : k.kind == "say" ? Color(0.95f, 0.85f, 0.4f) : k.kind == "mark" ? Color(1, 0.45f, 0.6f) : k.kind == "sound" ? Color(0.7f, 0.6f, 1) : Color(0.75f, 0.75f, 0.8f);
            if (k.seconds > 0 && k.kind != "animate")
            {
                c.roundRect(x, y - 8, max(4.0f, k.seconds * pps), 16, 5, Color(tint.r, tint.g, tint.b, 0.55f));
                if (k.kind == "say")
                    c.text(small, k.who, x + 5, y - 9, Color(0, 0, 0, 0.85f));
            }
            else if (k.kind == "animate")
            {
                c.roundRect(x - 3, y - 2, 6, 12, 2, tint);
                c.text(small, k.name, x + 5, y - 2, Color(tint.r, tint.g, tint.b, 0.9f));
            }
            else
            {
                float s = k.ease == "cut" ? 5 : 6;
                c.roundRect(x - s, y - s - (k.kind == "move" ? 4 : 0), s * 2, s * 2, k.ease == "cut" ? 1 : s, tint);
            }
        }
        float at = left + scene.time * pps;
        c.line(at, top - 12, at, top + rowHeight * rows.length() + 4, 2, Color(1, 1, 1, 0.9f));
        c.text(small, formatFloat(scene.time, "", 0, 1) + " s" + (lastMark.isEmpty() ? "" : "   heard \"" + lastMark + "\""), 32, top - 34, Color(1, 1, 1, 0.8f));
    }
}
