// Morph targets, or blend shapes: a model carries shapes of itself, and each vertex is pulled toward them by a
// weight. A blob squashes, stretches, twists and grows spikes as you mix them; one plays its own wobble, which is an
// animation of weights in the file, with a held shape mixed in over it.

class MorphsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ blob = Assets::model("shared:model/blob.glb");
    Entity@ mixed;
    Entity@ wobbler;
    array<float> weights;
    uint chosen = 0;
    bool wobbling = true;

    void onEnter()
    {
        Space::sky(Color(0.16f, 0.2f, 0.3f), Color(0.5f, 0.52f, 0.6f));
        Space::ambient(Color(0.45f, 0.5f, 0.6f), Color(0.2f, 0.18f, 0.16f));
        Space::sun(Vec3(0.4f, 0.9f, 0.6f), Color(1, 0.95f, 0.88f));
        Space::shadows(0.6f, 10);
        Mesh@ floor = Mesh();
        floor.quad(Vec3(-20, 0, 20), Vec3(20, 0, 20), Vec3(20, 0, -20), Vec3(-20, 0, -20), Color(0.32f, 0.34f, 0.4f));
        Space::spawn(Vec3()).mesh(floor);
        @mixed = Space::spawn(Vec3(-1.8f, 1.2f, 0));
        mixed.model(blob);
        @wobbler = Space::spawn(Vec3(1.8f, 1.2f, 0));
        wobbler.model(blob);
    }

    void update(float dt)
    {
        if (mixed.morphs == 0)
            return;   // the model hasn't come yet
        if (weights.length() != mixed.morphs)
            weights.resize(mixed.morphs);
        if (Input::repeated("down"))
            chosen = (chosen + 1) % weights.length();
        if (Input::repeated("up"))
            chosen = (chosen + weights.length() - 1) % weights.length();
        float by = Input::move.x;
        if (abs(by) > 0.2f)
            weights[chosen] = clamp(weights[chosen] + by * dt, 0, 1);
        if (Input::pressed("alternate"))
            for (uint i = 0; i < weights.length(); i++)
                weights[i] = 0;
        for (uint i = 0; i < weights.length(); i++)
            mixed.morph(mixed.morphName(i), weights[i]);
        mixed.orientation = Quat(Vec3(0, 1, 0), App::time * 17);

        // The file's own animation of weights, and a twist held over it.
        if (Input::pressed("accept"))
            wobbling = !wobbling;
        wobbler.animate("wobble");
        wobbler.animationSpeed = 0.8f;
        if (wobbling)
            wobbler.unmorph("twist");
        else
            wobbler.morph("twist", 0.5f + 0.5f * sin(App::time * 2));
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::camera(Vec3(0, 2.4f, 7.5f), Vec3(0, 1.1f, 0), 45);
        Space::draw(c);
        c.roundRect(24, 22, 330, 40 + 30 * float(weights.length()), 16, Color(0, 0, 0, 0.45f));
        for (uint i = 0; i < weights.length(); i++)
        {
            float y = 38 + 30 * float(i);
            Color tint = i == chosen ? Color(1, 0.85f, 0.4f) : Color(0.9f, 0.9f, 0.9f);
            c.text(font, mixed.morphName(i), 44, y - 4, tint);
            c.roundRect(150, y + 4, 180, 10, 4, Color(1, 1, 1, 0.15f));
            c.roundRect(150, y + 4, 4 + 176 * weights[i], 10, 4, tint);
        }
        Vec2 p;
        if (Space::toScreen(mixed.worldPlace + Vec3(0, 1.7f, 0), p))
            label(c, "mixed by hand", p);
        if (Space::toScreen(wobbler.worldPlace + Vec3(0, 1.7f, 0), p))
            label(c, wobbling ? "its own animation" : "animation, twist held over it", p);
        c.roundRect(20, 660, c.width - 40, 42, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Up, down: a shape   Left, right: its weight   Alternate: none   Accept: " + (wobbling ? "hold a twist" : "let it go"), 40, 668);
    }

    void label(Canvas@ c, const string &in text, const Vec2 &in at)
    {
        float w = font.measure(text).x;
        c.roundRect(at.x - w / 2 - 10, at.y - 30, w + 20, 32, 10, Color(0, 0, 0, 0.45f));
        c.text(font, text, at.x - w / 2, at.y - 27);
    }
}
