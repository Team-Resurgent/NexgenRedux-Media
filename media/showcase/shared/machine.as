// The look the screens for one kind of machine share (Desktop, Disks, Console, Xbox 360): a title, sections headed as
// the menu heads them, and cards of facts, each a label and a value, with meters and cards to press. A fact is found
// again by its id, so a screen builds its page once and puts new values into it as they change.

Font@ machineBold = Assets::font("engine:freesans.sfn", 28);

// The page: its title and what it is, then a column that scrolls to whatever is gone to.
Widget@ machinePage(const string &in title, const string &in about)
{
    Ui::theme("shared:machine.json");
    Widget@ page = Ui::root;
    page.pad(52, 34, 52, 12);
    page.gap = 10;
    Widget@ names = page.column(2);
    names.label(title, "title");
    names.label(about, "small");
    Widget@ body = page.scroll(10);
    body.grow = 1;
    body.id = "body";
    return body;
}

// A note along the bottom, as what the buttons do.
void machineFooter(const string &in text)
{
    Widget@ help = Ui::root.label(text, "small");
    help.self = PlaceCenter;
}

// A heading, bold, with a line in its colour on to the edge; then a grid for its cards.
Widget@ machineSection(Widget@ body, const string &in name, const Color &in color = Color(1, 1, 1, 1), float columnWidth = 280)
{
    Widget@ heading = body.custom(WidgetDraw(machineHeading));
    heading.height = body.children <= 1 ? 40 : 58;
    heading.text = name;
    heading.color = color;
    Widget@ grid = body.grid(0, 14);
    grid.columnWidth = columnWidth;
    return grid;
}

void machineHeading(Canvas@ c, Widget@ w)
{
    float y = w.place.y + w.size.y - 36;
    c.text(machineBold, w.text, w.place.x + 0.8f, y, White);
    float width = c.text(machineBold, w.text, w.place.x, y, White);
    c.rect(w.place.x + width + 16, y + 17, w.size.x - width - 16, 2, fade(w.color, 0.35f));
}

// A card of facts, with a stripe in its colour by its title. Each can be gone to, so the d-pad moves over them all and
// the page scrolls to follow; pressing one does nothing.
Widget@ machineCard(Widget@ grid, const string &in title, const Color &in color)
{
    Widget@ button = grid.button("");
    button.style = "card";
    Widget@ card = button.column(6);
    card.grow = 1;
    Widget@ top = card.row(10);
    Widget@ stripe = top.custom(WidgetDraw(machineStripe));
    stripe.width = 5;
    stripe.height = 24;
    stripe.color = color;
    top.label(title, "tile");
    return card;
}

void machineStripe(Canvas@ c, Widget@ w) { c.roundRect(w.place.x, w.place.y + 3, 5, 22, 2.5f, w.color); }

// A label and its value on one line; the value is found again by id.
Widget@ machineFact(Widget@ card, const string &in label, const string &in id, const string &in value = "")
{
    Widget@ row = card.row(10);
    Widget@ name = row.label(label, "label");
    name.minWidth = 92;
    Widget@ v = row.paragraph(value, "value");
    v.grow = 1;
    v.id = id;
    return v;
}

// A line of text on its own in a card, found again by id.
Widget@ machineLine(Widget@ card, const string &in id, const string &in value = "", const string &in style = "value")
{
    Widget@ v = card.paragraph(value, style);
    v.id = id;
    return v;
}

// How full something is, 0 to 1.
Widget@ machineMeter(Widget@ card, const string &in id, float value = 0)
{
    Widget@ m = card.progress(value);
    m.style = "meter";
    m.id = id;
    return m;
}

// A label, a meter and its value, on one line: the meter is "<id>Meter".
Widget@ machineMeterFact(Widget@ card, const string &in label, const string &in id)
{
    Widget@ row = card.row(10);
    Widget@ name = row.label(label, "label");
    name.minWidth = 92;
    Widget@ m = row.progress(0);
    m.style = "meter";
    m.grow = 1;
    m.id = id + "Meter";
    m.self = PlaceCenter;
    Widget@ v = row.label("", "value");
    v.minWidth = 64;
    v.id = id;
    return v;
}

// Puts a new value into what has that id, if it is there.
void machinePut(const string &in id, const string &in value)
{
    Widget@ w = Ui::find(id);
    if (w !is null)
        w.text = value;
}

void machinePut(const string &in id, float value)
{
    Widget@ w = Ui::find(id);
    if (w !is null)
        w.value = value;
}

// A card to press, which says under it what came of it: that line is "<id>".
Widget@ machineAction(Widget@ grid, const string &in title, const string &in about, const Color &in color, WidgetEvent@ pressed, const string &in id)
{
    Widget@ button = grid.button("", pressed);
    button.style = "row";
    Widget@ row = button.row(12);
    row.align = PlaceStretch;
    Widget@ stripe = row.custom(WidgetDraw(machineStripe));
    stripe.width = 5;
    stripe.height = 24;
    stripe.color = color;
    Widget@ text = row.column(5);
    text.grow = 1;
    text.label(title, "tile");
    text.paragraph(about, "small");
    machineLine(text, id, "", "result");
    return button;
}

void machineBackground(Canvas@ c)
{
    c.designHeight(720);
    c.gradient(0, 0, c.width, 720, Color(0.07f, 0.09f, 0.16f), Color(0.03f, 0.03f, 0.06f));
    Ui::draw(c);
}

string machineYes(bool v) { return v ? "yes" : "no"; }
