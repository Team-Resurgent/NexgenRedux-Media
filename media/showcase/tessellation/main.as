// Tessellation: the GPU cuts each triangle into more as it draws it, the nearer the more. A street of a few big
// squares becomes cobbles, pushed up by a height map and lit as they slope; a ball of a few flat faces is rounded
// between its corners' directions. Lines shows the triangles appearing as the camera comes near.

class TessellationScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Texture@ cobbles = Assets::texture("shared:picture/cobbles.png");
    Texture@ heights = Assets::texture("shared:picture/cobbles-height.png");
    Entity@ street;
    Entity@ ball;
    bool on = true;
    float most = 32;
    float along = 0;

    void onEnter()
    {
        Space::sky(Color(0.35f, 0.5f, 0.75f), Color(0.85f, 0.82f, 0.78f));
        Space::fog(Color(0.85f, 0.82f, 0.78f), 30, 70);
        Space::sun(Vec3(-0.5f, 0.45f, 0.4f), Color(1, 0.92f, 0.8f));
        Space::ambient(Color(0.4f, 0.45f, 0.55f), Color(0.25f, 0.22f, 0.2f));
        Space::shadows(0.6f, 30);

        // The street: big squares, its picture every four metres, eight stones across.
        Mesh@ road = Mesh();
        for (int z = -30; z < 30; z += 2)
            for (int x = -4; x < 4; x += 2)
            {
                uint a = road.vertex(Vec3(x, 0, z + 2), Vec3(0, 1, 0), White, x / 4.0f, (z + 2) / 4.0f);
                uint b = road.vertex(Vec3(x + 2, 0, z + 2), Vec3(0, 1, 0), White, (x + 2) / 4.0f, (z + 2) / 4.0f);
                uint c = road.vertex(Vec3(x + 2, 0, z), Vec3(0, 1, 0), White, (x + 2) / 4.0f, z / 4.0f);
                uint d = road.vertex(Vec3(x, 0, z), Vec3(0, 1, 0), White, x / 4.0f, z / 4.0f);
                road.triangle(a, b, c);
                road.triangle(a, c, d);
            }
        @street = Space::spawn(Vec3());
        street.mesh(road);
        street.skin(cobbles, true);
        street.material(0, 0.8f);

        // Walls either side, to give it a place.
        Mesh@ walls = Mesh();
        walls.box(Vec3(-6.5f, 3, 0), Vec3(5, 6, 60), Color(0.72f, 0.66f, 0.58f));
        walls.box(Vec3(6.5f, 3, 0), Vec3(5, 6, 60), Color(0.66f, 0.62f, 0.6f));
        Space::spawn(Vec3()).mesh(walls);

        // A ball of only a few flat faces, rounded where tessellated.
        Mesh@ few = Mesh();
        few.sphere(Vec3(), 0.8f, Color(0.85f, 0.4f, 0.3f), 6);
        @ball = Space::spawn(Vec3(1.8f, 0.9f, 4));
        ball.mesh(few);
        ball.material(0, 0.35f);
        apply();
    }

    void apply()
    {
        street.tessellate(on ? most : 0, heights, 0.1f, 0, 1.5f, 22);
        ball.tessellate(on ? most : 0, null, 0, 1, 2, 30);
    }

    void onLeave()
    {
        Space::lines = false;
    }

    void update(float dt)
    {
        if (Input::pressed("accept"))
        {
            on = !on;
            apply();
        }
        if (Input::pressed("alternate"))
            Space::lines = !Space::lines;
        if (abs(Input::move.x) > 0.2f)
        {
            most = clamp(most + Input::move.x * 20 * dt, 2, 64);
            apply();
        }
        along += dt;
        ball.orientation = Quat(Vec3(0, 1, 0), along * 20);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        float z = 9 - (along * 0.8f) % 26;
        Space::camera(Vec3(-1.2f, 1.6f, z), Vec3(0.6f, 0.2f, z - 6), 60);
        Space::draw(c);
        c.roundRect(24, 22, 520, 80, 14, Color(0, 0, 0, 0.45f));
        string state = !Space::tessellates ? "This GPU draws them as they are" : on ? "Tessellated: up to " + formatInt(int(most)) + " pieces an edge" : "As they are made";
        c.text(font, state, 42, 32);
        c.text(font, "Near: cut finest   Far: as made", 42, 64, Color(0.8f, 0.85f, 0.9f));
        c.roundRect(20, 660, c.width - 40, 42, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Accept: " + (on ? "as made" : "tessellate") + "   Alternate: " + (Space::lines ? "solid" : "lines") + "   Left, right: how finely", 40, 668);
    }
}
