// The home screen: a tile for every other screen that was found.

class MainScreen : Screen
{
    Widget@ list;
    Widget@ status;
    Widget@ menuRoom;   // room for the menu button a touch screen has in the corner
    Widget@ help;
    Widget@ underHelp;   // room for the on-screen pad's Back and Start, while it shows
    int helpFor = 0;   // 0 keys, 1 a pad, 2 a finger
    array<uint> tiles;      // indices of the screens on offer, in their order
    array<string> headings; // each category's heading, as it is written, and the category it is for
    array<string> headingFor;
    Font@ bold = Assets::font("engine:freesans.sfn", 30);
    Color accent(const string &in category)
    {
        if (category == "Drawing") return Blue;
        if (category == "Sprites") return Green;
        if (category == "Effects") return Purple;
        if (category == "Interface") return Orange;
        if (category == "Games") return Red;
        if (category == "Sound") return Yellow;
        if (category == "Scene") return Color(0.35f, 0.85f, 0.85f);
        if (category == "3D") return Color(1, 0.45f, 0.7f);
        if (category == "Network") return Color(0.55f, 0.6f, 1);
        if (category == "This machine") return White;
        return Gray;
    }

    void onEnter()
    {
        // On a touch device with no pad, the demos are played with one drawn on the screen; the tiles here are tapped.
        Input::touchPadStart = TouchPadFull;
        Input::touchPad = TouchPadOff;

        for (uint i = 0; i < Screens::count; i++)
            if (Screens::id(i) != "main")
                tiles.insertLast(i);

        Ui::theme("asset:theme.json");
        Widget@ page = Ui::root;
        page.pad(52, 40, 52, 14);
        page.gap = 18;
        Widget@ top = page.row();
        Widget@ names = top.column(2);
        names.grow = 1;
        names.label("Nexgen Redux", "title");
        names.label("A showcase of the engine, " + App::version + ". Every tile is one script.", "small");
        @status = top.label("", "small");
        status.self = PlaceStart;
        @menuRoom = top.space(64);
        menuRoom.visible = Input::touchMenuShown;
        // One list, broken by a heading where each category starts: what only this machine has comes first, to test it.
        array<string> categories = { "This machine" };
        for (uint i = 0; i < tiles.length(); i++)
            if (categories.find(Screens::category(tiles[i])) < 0)
                categories.insertLast(Screens::category(tiles[i]));
        @list = page.scroll(10);
        list.grow = 1;
        for (uint k = 0; k < categories.length(); k++)
        {
            Widget@ grid;
            for (uint i = 0; i < tiles.length(); i++)
            {
                if (Screens::category(tiles[i]) != categories[k])
                    continue;
                if (grid is null)
                {
                    string name = categories[k] == "" ? "Other" : categories[k];
                    Widget@ heading = list.custom(WidgetDraw(this.heading));
                    heading.height = k == 0 ? 44 : 66;      // room above each but the first
                    heading.tag = int(headings.length());
                    headings.insertLast(name == "This machine" ? name + ": " + App::platform : name);
                    headingFor.insertLast(categories[k]);
                    @grid = list.grid(0, 16);
                    grid.columnWidth = 250;
                }
                tile(grid, tiles[i]);
            }
        }
        list.focus();
        helpFor = helpNow();
        @help = page.label(helpText(), "small");
        help.self = PlaceCenter;
        @underHelp = page.space(84);
        underHelp.visible = Input::touchPadShown;
    }

    // Whether this machine lacks what a screen is made to show off: it still opens, drawn the way it can be.
    bool missing(uint screen)
    {
        return Screens::needs(screen) == "rays" && !Space::canTrace;
    }

    void tile(Widget@ grid, uint screen)
    {
        Widget@ row = grid.button("", WidgetEvent(this.onOpen)).row(12);
        row.parent.style = "row";
        row.parent.tag = int(screen);
        row.parent.height = 118;
        row.align = PlaceStretch;
        Widget@ stripe = row.custom(WidgetDraw(this.stripe));
        stripe.width = 6;
        stripe.height = 28;
        stripe.tag = int(screen);
        Widget@ text = row.column(6);
        text.grow = 1;
        text.label(Screens::title(screen), "tile");
        text.paragraph(missing(screen) ? "No ray tracing on this GPU: shown without it" : Screens::description(screen), "small");
    }

    // A category's heading: its name in bold, and a line in its colour on to the edge.
    void heading(Canvas@ c, Widget@ w)
    {
        Vec2 p = w.place;
        float y = p.y + w.size.y - 40;
        Color color = accent(headingFor[uint(w.tag)]);
        c.text(bold, headings[uint(w.tag)], p.x + 0.8f, y, White);
        float width = c.text(bold, headings[uint(w.tag)], p.x, y, White);
        c.rect(p.x + width + 18, y + 19, w.size.x - width - 18, 2, fade(color, 0.35f));
    }

    void stripe(Canvas@ c, Widget@ w)
    {
        Vec2 p = w.place;
        c.roundRect(p.x, p.y + 3, 6, 25, 3, accent(Screens::category(uint(w.tag))));
    }

    void onOpen(Widget@ w) { Screens::push(Screens::id(uint(w.tag))); }

    string helpText()
    {
        if (helpFor == 1) return "A  open     Start  menu     Hold Back  menu from anywhere";
        if (helpFor == 2) return "Tap a tile to open it     The button in the corner is the menu";
        return "Enter  open     Arrows  move     Escape  menu from anywhere";
    }

    // A pad's buttons once one is used, or drawn on the screen; a finger's where only the menu button is; the keys' again
    // once they are used.
    int helpNow()
    {
        if (Input::usingPad || Input::touchPadShown) return 1;
        return Input::touchMenuShown ? 2 : 0;
    }

    void update(float dt)
    {
        int now = helpNow();
        if (now != helpFor)
        {
            helpFor = now;
            help.text = helpText();
        }
        if (menuRoom.visible != Input::touchMenuShown)
            menuRoom.visible = Input::touchMenuShown;
        if (underHelp.visible != Input::touchPadShown)
            underHelp.visible = Input::touchPadShown;
        status.text = App::platform + "  |  " + App::gpu + "  |  " + formatInt(int(App::fps + 0.5f)) + " fps";
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        c.gradient(0, 0, c.width, 720, Color(0.07f, 0.09f, 0.16f), Color(0.03f, 0.03f, 0.06f));
        for (uint i = 0; i < 5; i++)
        {
            float t = App::time * 0.15f + float(i) * 1.3f;
            c.circle(c.width * 0.5f + sin(t) * 620, 360 + cos(t * 1.3f) * 330, 160, fade(hsv(0.55f + float(i) * 0.05f, 0.7f, 0.9f), 0.05f));
        }
        Ui::draw(c);
    }
}
