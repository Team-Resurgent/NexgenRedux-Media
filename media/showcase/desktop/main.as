// What a computer's own system does for a game: its dialogs to open and save a file, its notices, its voice, keeping
// the screen on, what was given on the command line, and how full the pads' batteries are. Each card does its thing
// when it is pressed, and says what came of it.

class DesktopScreen : Screen
{
    array<Widget@> results;     // under each card, what came of pressing it
    Widget@ given;
    Font@ small = Assets::font("engine:freesans.sfn", 17);

    void onEnter()
    {
        Ui::theme("asset:theme.json");
        Widget@ page = Ui::root;
        page.pad(52, 40, 52, 14);
        page.gap = 16;
        Widget@ names = page.column(2);
        names.label("Desktop", "title");
        names.label("What " + App::platform + " itself does for a game, through System and Input", "small");

        page.label("Try each", "section");
        Widget@ grid = page.grid(0, 16);
        grid.columnWidth = 250;
        card(grid, "Open a file", "The system's dialog: it comes in as the player's own", Blue, WidgetEvent(this.open));
        card(grid, "Open a folder", "Each file in it comes in as the player's own", Color(0.35f, 0.85f, 0.85f), WidgetEvent(this.openFolder));
        card(grid, "Save a file", "Written where the player chose, and nowhere else", Green, WidgetEvent(this.save));
        card(grid, "A notice", "Shown by the system, outside the window", Orange, WidgetEvent(this.notice));
        card(grid, "Speak", "The system's own voice", Purple, WidgetEvent(this.speak));
        card(grid, "Keep awake", "The screen stays on, for a film or a wait", Yellow, WidgetEvent(this.awake));
        results[5].text = "Off";

        page.label("This machine", "section");
        Widget@ info = page.grid(0, 16);
        info.columnWidth = 380;
        Widget@ line = info.panel();
        line.style = "card";
        line.label("Command line", "tile");
        @given = line.paragraph("", "small");
        Widget@ pads = info.panel();
        pads.style = "card";
        pads.label("Pad batteries", "tile");
        Widget@ bars = pads.custom(WidgetDraw(this.batteries));
        bars.height = 44;

        page.space();
        Widget@ help = page.label(Input::usingPad ? "A  try it     Hold Back  menu" : "Enter  try it     Arrows  move     Escape  menu", "small");
        help.self = PlaceCenter;
        grid.focus();
    }

    void card(Widget@ grid, const string &in title, const string &in about, const Color &in color, WidgetEvent@ pressed)
    {
        Widget@ button = grid.button("", pressed);
        button.style = "row";
        button.tag = int(results.length());
        Widget@ row = button.row(12);
        row.align = PlaceStretch;
        Widget@ stripe = row.custom(WidgetDraw(this.stripe));
        stripe.width = 6;
        stripe.height = 28;
        stripe.color = color;
        Widget@ text = row.column(6);
        text.grow = 1;
        text.label(title, "tile");
        text.paragraph(about, "small");
        Widget@ result = text.paragraph("", "result");
        results.insertLast(result);
    }

    void stripe(Canvas@ c, Widget@ w) { c.roundRect(w.place.x, w.place.y + 3, 6, 25, 3, w.color); }

    void open(Widget@ w)
    {
        string name = System::chooseFile("Open a picture", "png;jpg;bmp");
        Pixels@ p = name == "" ? null : Assets::pixels(name);
        results[0].text = name == "" ? "Nothing was chosen" : name + (p !is null ? ", " + p.width + " by " + p.height : "");
    }

    void openFolder(Widget@ w)
    {
        array<string>@ names = System::chooseFolder("Open a folder");
        string first = "";
        for (uint i = 0; i < names.length() && i < 3; i++)
            first += (i > 0 ? ", " : ": ") + names[i].substr(4);
        results[1].text = names.length() == 0 ? "Nothing was chosen, or it was empty" : names.length() + " files" + first + (names.length() > 3 ? "..." : "");
    }

    void save(Widget@ w)
    {
        string name = System::chooseFile("Save a note", "txt", true, "note.txt");
        results[2].text = name == "" ? "Nothing was chosen" : System::writeChosen("Written by Nexgen at " + System::clock() + "\n") ? "Saved as " + name : "It couldn't be written";
    }

    void notice(Widget@ w) { results[3].text = System::notify("Nexgen", "A notice from the Desktop screen") ? "Sent" : "There is no way to send one here"; }
    void speak(Widget@ w) { results[4].text = System::say("Hello from Nexgen.") ? "Said aloud" : "There is no voice here"; }

    void awake(Widget@ w)
    {
        System::keepAwake = !System::keepAwake;
        results[5].text = System::keepAwake ? "On: the screen won't sleep" : "Off";
    }

    void update(float dt)
    {
        array<string>@ args = System::arguments;
        string text = "";
        for (uint i = 0; i < args.length(); i++)
            text += (i > 0 ? " " : "") + args[i];
        given.text = args.length() == 0 ? "Nothing followed -- (try nexgen -- level3)" : text;
    }

    void batteries(Canvas@ c, Widget@ w)
    {
        float x = w.place.x, y = w.place.y, width = (w.size.x - 36) / 4;
        for (uint p = 0; p < 4; p++)
        {
            int b = Input::padBattery(p);
            float left = x + float(p) * (width + 12);
            c.roundRect(left, y + 18, width, 14, 7, Color(1, 1, 1, 0.08f));
            if (b >= 0)
                c.roundRect(left, y + 18, width * float(b) / 100, 14, 7, b > 25 ? Green : Red);
            c.text(small, "Pad " + (p + 1) + (b < 0 ? "  -" : "  " + b + "%"), left, y, Color(0.65f, 0.7f, 0.78f));
        }
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        c.gradient(0, 0, c.width, 720, Color(0.07f, 0.09f, 0.16f), Color(0.03f, 0.03f, 0.06f));
        Ui::draw(c);
    }
}
