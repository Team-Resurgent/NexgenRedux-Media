// Models lit physically, as glTF's materials say: plastics and metals from polished to rough, a normal map of bumps,
// light of its own from a map, occlusion from one, metal and roughness from one, and a mirror. What shines shows the
// sky: its colours, or, with Accept, a picture all round.

class MaterialsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Model@ spheres = Assets::model("asset:materials.glb");
    Texture@ clouds = Assets::texture("shared:picture/sky-clouds.png");
    Entity@ shown;
    Entity@ lamp;
    bool picture = false;
    float t = 0;

    void onEnter()
    {
        Space::sky(Color(0.25f, 0.42f, 0.72f), Color(0.75f, 0.8f, 0.86f));
        Space::sun(Vec3(0.5f, 0.8f, 0.6f), Color(1, 0.96f, 0.9f));
        Space::ambient(Color(0.42f, 0.48f, 0.6f), Color(0.22f, 0.2f, 0.18f));
        Space::shadows(0.5f, 10);
        Mesh@ floor = Mesh();
        floor.plane(30, 30, 10, Color(0.3f, 0.32f, 0.36f));
        Space::spawn(Vec3(0, -1.75f, 0)).mesh(floor);
        @shown = Space::spawn(Vec3(0, 0.2f, 0));
        shown.model(spheres);
        @lamp = Space::spawn(Vec3(0, 0, 2));
        lamp.glow(0.15f, Color(1, 0.55f, 0.25f));
        lamp.light(Color(1, 0.55f, 0.25f), 5);
    }

    void update(float dt)
    {
        t += dt;
        if (Input::pressed("accept"))
        {
            picture = !picture;
            Space::skyPicture(picture ? clouds : null);
        }
        float a = sin(t * 0.25f) * 0.5f;
        Space::camera(Vec3(sin(a) * 7.5f, 1.2f, cos(a) * 7.5f), Vec3(0, 0.1f, 0));
        lamp.place = Vec3(sin(t * 0.9f) * 3.2f, 0.2f + sin(t * 0.5f) * 1.2f, 1.6f);
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        Space::draw(c);
        c.roundRect(20, 20, 760, 96, 12, Color(0, 0, 0, 0.45f));
        c.text(font, "Plastic, then metal, polished to rough; then bumps, glow, occlusion, a map, a mirror", 40, 32);
        c.text(font, "Showing the sky's " + (picture ? "picture" : "colours") + "     Accept: the other", 40, 72);
    }
}
