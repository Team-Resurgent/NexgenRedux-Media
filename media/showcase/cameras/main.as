// A CameraRig from engine:camera.as in each of its ways, an orthographic view, a camera that banks, and lines drawn in
// space to see what is going on. Accept changes the camera, alternate the lines.
#include "engine:camera.as"

class Cameras : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 24);
    Model@ robot = Assets::model("shared:model/robot.glb");
    array<string> names = { "Orbit", "Third person", "First person", "Flying", "Isometric", "Banking" };
    uint way = 0;
    CameraRig@ rig;
    Entity@ hero;
    array<Entity@> crates;
    bool lines = true;
    float t = 0;

    void onEnter()
    {
        Mesh@ floor = Mesh();
        floor.plane(40, 40, 20, Color(0.38f, 0.42f, 0.48f));
        Space::spawn(Vec3(0, 0, 0)).mesh(floor);
        for (int i = 0; i < 8; i++)
        {
            float a = float(i) * 0.785f;
            Entity@ e = Space::spawn(Vec3(cos(a) * 7, 0.6f, sin(a) * 7));
            e.shape(SolidBox, Color(0.85f, 0.55f + float(i % 3) * 0.1f, 0.25f));
            e.size = Vec3(1.2f, 1.2f, 1.2f);
            e.orientation = Quat(Vec3(0, 1, 0), float(i) * 25);
            e.cube(Vec3(1.2f, 1.2f, 1.2f));
            e.wall = true;
            crates.insertLast(e);
        }
        @hero = Space::spawn(Vec3(0, 0, 0));
        hero.model(robot);
        Space::sky(Color(0.12f, 0.16f, 0.3f), Color(0.5f, 0.45f, 0.5f));
        Space::sun(Vec3(0.4f, 0.7f, 0.5f), Color(1, 0.92f, 0.85f));
        Space::ambient(Color(0.3f, 0.32f, 0.4f), Color(0.2f, 0.2f, 0.22f));
        Space::shadows(0.6f, 20);
        choose(0);
    }

    void choose(uint which)
    {
        way = which;
        Space::orthographic = 0;
        Space::roll = 0;
        if (way == 0) { @rig = CameraRig(CameraOrbit); rig.target = Vec3(0, 1, 0); rig.distance = 9; }
        if (way == 1) { @rig = CameraRig(CameraThirdPerson); @rig.follow = hero; rig.smoothing = 0.85f; }
        if (way == 2) { @rig = CameraRig(CameraFirstPerson); @rig.follow = hero; }
        if (way == 3) { @rig = CameraRig(CameraFree); rig.place = Vec3(0, 3, 12); }
        if (way == 4) { @rig = CameraRig(CameraOrbit); rig.target = Vec3(0, 0, 0); rig.distance = 30; rig.pitch = -35; rig.yaw = 45; Space::orthographic = 18; }
        if (way == 5) { @rig = CameraRig(CameraThirdPerson); @rig.follow = hero; rig.smoothing = 0.85f; }
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept")) choose((way + 1) % names.length());
        if (Input::pressed("alternate")) lines = !lines;
        // The robot walks a circle by itself, unless it is being driven.
        if (way != 3 && way != 4)
        {
            Vec3 ahead = Vec3(sin(t * 0.5f), 0, cos(t * 0.5f));
            hero.place = Vec3(-cos(t * 0.5f) * 3.5f, 0, sin(t * 0.5f) * 3.5f);
            if (way != 2)
            {
                Quat goal = lookRotation(Vec3(ahead.z, 0, -ahead.x));
                hero.orientation = hero.orientation.slerp(goal, 0.2f);
            }
            hero.animate("walk");
        }
        if (way == 0) rig.yaw += dt * 12;
        if (way == 1 || way == 5) rig.yaw = moveTowards(rig.yaw, deltaAngle(0, hero.angles.y + 180) , 200 * dt);
        if (way == 4) rig.yaw += dt * 8;
        rig.update(dt);
        // Banking into the turn.
        if (way == 5) Space::roll = sin(t * 0.8f) * 18;
        if (lines)
        {
            Space::debugGrid(Vec3(0, 0.02f, 0), 20, 1, Color(0.55f, 0.6f, 0.7f));
            Space::debugRay(hero.worldPlace + Vec3(0, 1, 0), hero.orientation.forward() * 1.5f, Red);
            Space::debugSphere(hero.worldPlace + Vec3(0, 1, 0), 2.5f, Color(0.4f, 0.7f, 1));
            for (uint i = 0; i < crates.length(); i++)
            {
                bool near = crates[i].worldPlace.distance(hero.worldPlace) < 3.5f;
                Space::debugBox(crates[i].worldPlace, Vec3(1.3f, 1.3f, 1.3f), crates[i].orientation, near ? Yellow : Color(0.3f, 0.9f, 0.4f));
            }
        }
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(24, 22, 470, 108, 16, Color(0, 0, 0, 0.45f));
        c.text(font, "Camera: " + names[way] + (Space::orthographic > 0 ? "  (orthographic)" : ""), 44, 34);
        c.text(font, "Lines in space: " + (lines ? "on" : "off") + "   yellow: near the robot", 44, 62);
        c.text(font, "Right mouse or right stick looks; wheel zooms", 44, 90);
        c.roundRect(20, 660, c.width - 40, 42, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Accept: the next camera     Alternate: lines     Move: fly, when flying", 40, 668);
    }
}
