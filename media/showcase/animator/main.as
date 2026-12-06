#include "engine:states.as"

// An animation editor, written as any screen is. It shows a model's animations, puts marks where its feet come down,
// mixes them by points on a line or a plane, and joins states with links that go by themselves; what it makes is a file
// that AnimationStates.load reads. Drop a model or a graph on the window to open it, or start it as Cook does:
// nexgen --screen animator -- robot.glb robot-moves.json, with both in own:.

class AnimatorScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 17);
    Font@ big = Assets::font("engine:freesans.sfn", 20);
    Sound@ tick = Assets::sound("shared:sound/hat.wav");
    Model@ model;
    string modelName;
    string fileName = "moves.json";   // in own:
    Entity@ figure;
    AnimationStates@ graph;
    array<string> animations;
    array<string> models;
    bool arrived = false;
    int chosen = -1;          // a state
    int chosenLink = -1;
    int chosenMark = -1;
    bool running = false;
    bool paused = false;
    float speed = 1;
    float around = 0.5f, high = 0.25f, far = 4.5f;
    Vec3 middle(0, 0.9f, 0);
    float wide = 1280;
    string heardText;
    float heardFor = 0;

    // What the mouse holds.
    int held = 0;   // 0 nothing, 1 a state's box, 2 the timeline, 3 a mark, 4 the blend's point, 5 one of its animations, 6 the view
    int heldIndex = -1;
    Vec2 lastMouse;
    Vec2 grabbed;

    Widget@ modelChoice;
    Widget@ fileField;
    Widget@ stateList;
    Widget@ animationChoice;
    Widget@ inspector;
    Widget@ linkBox;
    Widget@ tryBox;
    Widget@ graphView;
    Widget@ planeView;
    Widget@ timeline;
    Widget@ playButton;
    Widget@ runToggle;
    Widget@ markField;
    Widget@ status;
    array<string> tryNames;
    array<Widget@> trySliders;

    void onEnter()
    {
        Ui::theme("asset:theme.json");
        Mesh@ floor = Mesh();
        for (int z = -6; z < 6; z++)
            for (int x = -6; x < 6; x++)
                floor.quad(Vec3(x, 0, z + 1), Vec3(x + 1, 0, z + 1), Vec3(x + 1, 0, z), Vec3(x, 0, z), (x + z) % 2 == 0 ? Color(0.3f, 0.33f, 0.4f) : Color(0.26f, 0.29f, 0.35f));
        Space::spawn(Vec3()).mesh(floor);
        Space::sky(Color(0.16f, 0.2f, 0.32f), Color(0.42f, 0.44f, 0.5f));
        Space::fog(Color(0.42f, 0.44f, 0.5f), 10, 30);
        Space::sun(Vec3(0.4f, 0.9f, 0.6f), Color(0.95f, 0.92f, 0.86f));
        Space::shadows(0.6f, 8);
        @figure = Space::spawn(Vec3());
        @graph = AnimationStates(figure);

        array<string> shared = Assets::list("shared:model");
        for (uint i = 0; i < shared.length(); i++)
            if (isModel(shared[i]))
                models.insertLast("shared:model/" + shared[i]);
        array<string> own = Assets::list("own:");
        for (uint i = 0; i < own.length(); i++)
            if (isModel(own[i]))
                models.insertLast("own:" + own[i]);
        build();

        // As Cook starts it: a model and a graph in own:. Otherwise the robot and its moves.
        array<string>@ given = System::arguments;
        if (given.length() > 0)
        {
            openModel("own:" + given[0]);
            fileName = given.length() > 1 ? given[1] : baseOf(given[0]) + "-moves.json";
            if (given.length() > 1 && !graph.load("own:" + fileName))
                Ui::toast("A new graph: " + fileName);
        }
        else
        {
            openModel("shared:model/robot.glb");
            graph.load("asset:robot-moves.json");
            fileName = "robot-moves.json";
        }
        fileField.text = fileName;
        graph.start();
        choose(graph.states.length() > 0 ? 0 : -1);
    }

    // Without spaces at either end.
    string clean(const string &in text)
    {
        int a = 0, b = int(text.length());
        while (a < b && (text[uint(a)] == 32 || text[uint(a)] == 9))
            a++;
        while (b > a && (text[uint(b - 1)] == 32 || text[uint(b - 1)] == 9))
            b--;
        return text.substr(uint(a), uint(b - a));
    }

    // 0 for one not found.
    int none(int found) { return found < 0 ? 0 : found; }

    string lower(const string &in text)
    {
        string made = text;
        for (uint i = 0; i < made.length(); i++)
            if (made[i] >= 65 && made[i] <= 90)
                made[i] = made[i] + 32;
        return made;
    }

    bool isModel(const string &in name)
    {
        string n = lower(name);
        return n.findLast(".glb") >= 0 || n.findLast(".gltf") >= 0 || n.findLast(".fbx") >= 0;
    }

    string baseOf(const string &in name)
    {
        int slash = name.findLast("/") > name.findLast(":") ? name.findLast("/") : name.findLast(":");
        string base = name.substr(slash + 1);
        int dot = base.findLast(".");
        return dot > 0 ? base.substr(0, dot) : base;
    }

    void openModel(const string &in name)
    {
        @model = Assets::model(name);
        modelName = name;
        figure.model(model);
        arrived = false;
        animations.resize(0);
        int at = models.find(name);
        if (at < 0)
        {
            models.insertLast(name);
            modelChoice.items(models);
            at = int(models.length()) - 1;
        }
        modelChoice.chosen = at;
    }

    // --- The panels ---

    void build()
    {
        Widget@ page = Ui::root;
        page.padding = 12;
        page.gap = 8;
        Widget@ top = page.row(8);
        top.label("Animation editor", "heading");
        @modelChoice = top.choice(models, 0, WidgetEvent(this.onModel));
        modelChoice.width = 260;
        top.space();
        @fileField = top.field(fileName, "Saved as, in own:");
        fileField.width = 220;
        top.button("Open", WidgetEvent(this.onOpen));
        top.button("Save", WidgetEvent(this.onSave));

        Widget@ sides = page.row(0);
        sides.grow = 1;
        sides.align = PlaceStretch;
        Widget@ left = sides.panel();
        left.style = "side";
        left.width = 330;
        Widget@ tabs = left.tabs();
        tabs.grow = 1;
        Widget@ states = tabs.tab("States");
        @stateList = states.list(0, 38, WidgetRow(this.fillState));
        stateList.height = 150;
        stateList.onClick(WidgetEvent(this.onState));
        @animationChoice = states.choice(array<string> = { "(no animations)" }, 0);
        Widget@ adds = states.row(6);
        adds.button("Add", WidgetEvent(this.onAddState)).grow = 1;
        adds.button("Blend", WidgetEvent(this.onAddBlend)).grow = 1;
        adds.button("Delete", WidgetEvent(this.onDeleteState)).grow = 1;
        @inspector = states.scroll(6);
        inspector.grow = 1;
        Widget@ ways = tabs.tab("Links");
        @linkBox = ways.scroll(6);
        linkBox.grow = 1;
        Widget@ trying = tabs.tab("Try");
        @runToggle = trying.toggle("Run the graph", false, WidgetEvent(this.onRun));
        trying.paragraph("Running, it goes by itself from these values, as a game would set them. The stick sets a plane's, and Accept and Alternate pull the first triggers.", "small");
        @tryBox = trying.scroll(6);
        tryBox.grow = 1;

        Widget@ centre = sides.column(8);
        centre.grow = 1;
        centre.space().grow = 1;
        Widget@ bottom = centre.panel();
        bottom.style = "side";
        @status = bottom.label("", "small");
        @timeline = bottom.custom(WidgetDraw(this.drawTimeline));
        timeline.height = 64;
        Widget@ under = bottom.row(6);
        @playButton = under.button("Pause", WidgetEvent(this.onPlay));
        playButton.width = 96;
        Widget@ slower = under.slider(1, 0.1f, 2, WidgetEvent(this.onSpeed));
        slower.step = 0.1f;
        slower.width = 90;
        under.space();
        @markField = under.field("step", "Its name");
        markField.width = 90;
        under.button("Mark", WidgetEvent(this.onMark));
        under.button("Unmark", WidgetEvent(this.onDeleteMark));

        Widget@ right = sides.panel();
        right.style = "side";
        right.width = 340;
        right.label("States and links: drag to place", "small");
        @graphView = right.custom(WidgetDraw(this.drawGraph));
        graphView.grow = 1;
        right.label("A blend's points: drag them, or where it is", "small");
        @planeView = right.custom(WidgetDraw(this.drawPlane));
        planeView.height = 230;
    }

    void fillState(Widget@ row, int i)
    {
        AnimationState@ s = graph.states[uint(i)];
        string kind = s.blend.length() == 0 ? s.animation + (s.loop ? "" : ", once") : (s.atPlane.length() > 0 ? "plane of " : "line of ") + s.blend.length();
        row.label(s.name + (graph.first == s.name ? " (start)" : "") + "   " + kind);
    }

    void listStates()
    {
        stateList.count = graph.states.length();
        stateList.refresh();
    }

    void choose(int which)
    {
        chosen = which;
        chosenMark = -1;
        chosenLink = -1;
        listStates();
        stateList.chosen = which;
        inspect();
        showLinks();
        showValues();
    }

    AnimationState@ now()
    {
        return chosen >= 0 && uint(chosen) < graph.states.length() ? graph.states[uint(chosen)] : null;
    }

    // --- A state, as the States tab shows it ---

    void inspect()
    {
        inspector.clear();
        AnimationState@ s = now();
        if (s is null)
        {
            inspector.paragraph("Add a state: one animation, or a blend of several.", "small");
            return;
        }
        inspector.label("Name", "small");
        Widget@ name = inspector.field(s.name, "Its name");
        name.onDone(WidgetEvent(this.onRename));
        inspector.toggle("Starts here", graph.first == s.name, WidgetEvent(this.onFirst));
        if (s.blend.length() == 0)
        {
            inspector.label("Plays", "small");
            inspector.choice(animations, none(animations.find(s.animation)), WidgetEvent(this.onAnimation));
            inspector.toggle("Loops", s.loop, WidgetEvent(this.onLoop));
            array<string> nexts = { "(stays)" };
            int at = 0;
            for (uint i = 0; i < graph.states.length(); i++)
                if (graph.states[i].name != s.name)
                {
                    nexts.insertLast(graph.states[i].name);
                    if (graph.states[i].name == s.next)
                        at = int(nexts.length()) - 1;
                }
            inspector.label("Once it ends, goes to", "small");
            inspector.choice(nexts, at, WidgetEvent(this.onNext));
            return;
        }
        bool plane = s.atPlane.length() > 0;
        inspector.toggle("On a plane: two values", plane, WidgetEvent(this.onPlaneToggle));
        inspector.label(plane ? "Mixed by, across and up" : "Mixed by", "small");
        Widget@ by = inspector.row(6);
        Widget@ one = by.field(s.by, "speed", WidgetEvent(this.onBy));
        one.grow = 1;
        if (plane)
        {
            Widget@ two = by.field(s.byY, "ahead", WidgetEvent(this.onByY));
            two.grow = 1;
        }
        inspector.label("Its animations, each at a point", "small");
        for (uint k = 0; k < s.blend.length(); k++)
        {
            Widget@ r = inspector.row(4);
            Widget@ c = r.choice(animations, none(animations.find(s.blend[k])), WidgetEvent(this.onBlendAnimation));
            c.tag = int(k);
            c.grow = 1;
            Widget@ x = r.field(formatFloat(plane ? s.atPlane[k].x : s.at[k], "", 0, 2), "", WidgetEvent(this.onBlendX));
            x.numeric = true;
            x.tag = int(k);
            x.width = 56;
            if (plane)
            {
                Widget@ y = r.field(formatFloat(s.atPlane[k].y, "", 0, 2), "", WidgetEvent(this.onBlendY));
                y.numeric = true;
                y.tag = int(k);
                y.width = 56;
            }
            Widget@ gone = r.button("x", WidgetEvent(this.onBlendRemove));
            gone.tag = int(k);
        }
        if (s.blend.length() < 8)
            inspector.button("Add the animation chosen above", WidgetEvent(this.onBlendAdd));
    }

    void onState(Widget@ w) { choose(w.chosen); }

    string fresh(const string &in wanted)
    {
        string name = wanted.isEmpty() ? "state" : wanted;
        for (int n = 2; graph.find(name) !is null; n++)
            name = wanted + n;
        return name;
    }

    Vec2 freePlace()
    {
        uint i = graph.states.length();
        return Vec2(20 + float(i % 3) * 100, 40 + float(i / 3) * 64);
    }

    void onAddState(Widget@ w)
    {
        if (animations.length() == 0)
            return;
        string animation = animations[uint(none(animationChoice.chosen))];
        string name = fresh(animation);
        graph.add(name, animation);
        graph.states[graph.states.length() - 1].place = freePlace();
        if (graph.first.isEmpty())
            graph.first = name;
        choose(int(graph.states.length()) - 1);
    }

    void onAddBlend(Widget@ w)
    {
        if (animations.length() == 0)
            return;
        string name = fresh("move");
        array<string> names = { animations[uint(none(animationChoice.chosen))] };
        graph.addBlend(name, names, array<float> = { 0 }, "speed");
        graph.states[graph.states.length() - 1].place = freePlace();
        if (graph.first.isEmpty())
            graph.first = name;
        choose(int(graph.states.length()) - 1);
    }

    void onDeleteState(Widget@ w)
    {
        AnimationState@ s = now();
        if (s is null)
            return;
        for (int i = int(graph.links.length()) - 1; i >= 0; i--)
            if (graph.links[uint(i)].from == s.name || graph.links[uint(i)].to == s.name)
                graph.links.removeAt(uint(i));
        for (uint i = 0; i < graph.states.length(); i++)
            if (graph.states[i].next == s.name)
                graph.states[i].next = "";
        if (graph.first == s.name)
            graph.first = "";
        graph.states.removeAt(uint(chosen));
        restart();
        choose(chosen < int(graph.states.length()) ? chosen : int(graph.states.length()) - 1);
    }

    void onRename(Widget@ w)
    {
        AnimationState@ s = now();
        string name = clean(w.text);
        if (s is null || name == s.name)
            return;
        if (name.isEmpty() || name == "*" || graph.find(name) !is null)
        {
            Ui::toast("Each needs a name of its own");
            w.text = s.name;
            return;
        }
        for (uint i = 0; i < graph.links.length(); i++)
        {
            if (graph.links[i].from == s.name)
                graph.links[i].from = name;
            if (graph.links[i].to == s.name)
                graph.links[i].to = name;
        }
        for (uint i = 0; i < graph.states.length(); i++)
            if (graph.states[i].next == s.name)
                graph.states[i].next = name;
        if (graph.first == s.name)
            graph.first = name;
        if (graph.state == s.name)
            graph.state = name;
        s.name = name;
        listStates();
        showLinks();
    }

    void onFirst(Widget@ w)
    {
        AnimationState@ s = now();
        if (s !is null && w.checked)
            graph.first = s.name;
        listStates();
    }

    void onAnimation(Widget@ w)
    {
        AnimationState@ s = now();
        if (s !is null && w.chosen >= 0)
            s.animation = animations[uint(w.chosen)];
        listStates();
    }

    void onLoop(Widget@ w)
    {
        AnimationState@ s = now();
        if (s !is null)
            s.loop = w.checked;
        listStates();
    }

    void onNext(Widget@ w)
    {
        AnimationState@ s = now();
        if (s !is null)
            s.next = w.chosen <= 0 ? "" : w.chosenText;
    }

    void onPlaneToggle(Widget@ w)
    {
        AnimationState@ s = now();
        if (s is null)
            return;
        if (w.checked && s.atPlane.length() == 0)
        {
            s.atPlane.resize(0);
            for (uint k = 0; k < s.blend.length(); k++)
                s.atPlane.insertLast(Vec2(0, s.at[k]));
            if (s.byY.isEmpty())
            {
                s.byY = s.by;
                s.by = "side";
            }
        }
        else if (!w.checked && s.atPlane.length() > 0)
        {
            s.at.resize(0);
            for (uint k = 0; k < s.blend.length(); k++)
                s.at.insertLast(s.atPlane[k].y);
            s.atPlane.resize(0);
            s.by = s.byY.isEmpty() ? s.by : s.byY;
            s.byY = "";
        }
        restart();
        inspect();
        showValues();
        listStates();
    }

    void onBy(Widget@ w)
    {
        AnimationState@ s = now();
        if (s !is null && !clean(w.text).isEmpty())
            s.by = clean(w.text);
        showValues();
    }

    void onByY(Widget@ w)
    {
        AnimationState@ s = now();
        if (s !is null && !clean(w.text).isEmpty())
            s.byY = clean(w.text);
        showValues();
    }

    void onBlendAnimation(Widget@ w)
    {
        AnimationState@ s = now();
        if (s !is null && w.chosen >= 0 && uint(w.tag) < s.blend.length())
            s.blend[uint(w.tag)] = animations[uint(w.chosen)];
        restart();
    }

    void onBlendX(Widget@ w)
    {
        AnimationState@ s = now();
        if (s is null || uint(w.tag) >= s.blend.length())
            return;
        float v = parseFloat(w.text);
        if (s.atPlane.length() > 0)
            s.atPlane[uint(w.tag)].x = v;
        else
            s.at[uint(w.tag)] = v;
        restart();
    }

    void onBlendY(Widget@ w)
    {
        AnimationState@ s = now();
        if (s !is null && uint(w.tag) < s.atPlane.length())
            s.atPlane[uint(w.tag)].y = parseFloat(w.text);
        restart();
    }

    void onBlendRemove(Widget@ w)
    {
        AnimationState@ s = now();
        if (s is null || s.blend.length() <= 1 || uint(w.tag) >= s.blend.length())
            return;
        s.blend.removeAt(uint(w.tag));
        if (s.atPlane.length() > 0)
            s.atPlane.removeAt(uint(w.tag));
        else
            s.at.removeAt(uint(w.tag));
        restart();
        inspect();
        listStates();
    }

    void onBlendAdd(Widget@ w)
    {
        AnimationState@ s = now();
        if (s is null || animations.length() == 0)
            return;
        s.blend.insertLast(animations[uint(none(animationChoice.chosen))]);
        if (s.atPlane.length() > 0)
            s.atPlane.insertLast(Vec2(0, float(s.blend.length() - 1)));
        else
            s.at.insertLast(s.at.length() > 0 ? s.at[s.at.length() - 1] + 1 : 0);
        restart();
        inspect();
        listStates();
    }

    // --- Links, as the Links tab shows them ---

    void showLinks()
    {
        linkBox.clear();
        AnimationState@ s = now();
        if (s is null)
        {
            linkBox.paragraph("Choose a state to see the links from it.", "small");
            return;
        }
        linkBox.label("From " + s.name + ", and from any", "small");
        for (uint i = 0; i < graph.links.length(); i++)
        {
            AnimationLink@ l = graph.links[i];
            if (l.from != s.name && l.from != "*")
                continue;
            string says = (l.from == "*" ? "any" : "") + " to " + l.to + ", " + formatFloat(l.change, "", 0, 2) + " s" + (l.atEnd ? ", at its end" : "")
                + (l.conditions.length() > 0 ? ", when " + l.conditions.length() : ", when asked");
            Widget@ b = linkBox.button(says, WidgetEvent(this.onLink));
            b.tag = int(i);
            if (int(i) == chosenLink)
                b.style = "button";
        }
        array<string> tos;
        for (uint i = 0; i < graph.states.length(); i++)
            if (graph.states[i].name != s.name)
                tos.insertLast(graph.states[i].name);
        if (tos.length() > 0)
        {
            linkBox.label("A new link to", "small");
            Widget@ r = linkBox.row(6);
            Widget@ to = r.choice(tos, 0);
            to.grow = 1;
            to.id = "to";
            r.button("From here", WidgetEvent(this.onNewLink)).tag = 0;
            r.button("From any", WidgetEvent(this.onNewLink)).tag = 1;
        }
        if (chosenLink < 0 || uint(chosenLink) >= graph.links.length())
            return;
        AnimationLink@ l = graph.links[uint(chosenLink)];
        linkBox.line();
        linkBox.label((l.from == "*" ? "Any" : l.from) + " to " + l.to, "plain");
        linkBox.label("Changes over " + formatFloat(l.change, "", 0, 2) + " seconds", "small");
        Widget@ change = linkBox.slider(l.change, 0, 1, WidgetEvent(this.onChange));
        change.step = 0.05f;
        linkBox.toggle("Waits for it to finish", l.atEnd, WidgetEvent(this.onAtEnd));
        linkBox.label("Goes by itself when all of these hold", "small");
        array<string> tests = { ">", "<", ">=", "<=", "==", "!=" };
        for (uint k = 0; k < l.conditions.length(); k++)
        {
            AnimationCondition@ c = l.conditions[k];
            Widget@ r = linkBox.row(4);
            Widget@ v = r.field(c.value, "value", WidgetEvent(this.onWhenValue));
            v.tag = int(k);
            v.grow = 1;
            Widget@ t = r.choice(tests, none(tests.find(c.test)), WidgetEvent(this.onWhenTest));
            t.tag = int(k);
            t.width = 70;
            Widget@ n = r.field(formatFloat(c.than, "", 0, 2), "", WidgetEvent(this.onWhenThan));
            n.numeric = true;
            n.tag = int(k);
            n.width = 56;
            r.button("x", WidgetEvent(this.onWhenRemove)).tag = int(k);
        }
        linkBox.button("Add a condition", WidgetEvent(this.onWhenAdd));
        linkBox.button("Delete this link", WidgetEvent(this.onDeleteLink));
    }

    AnimationLink@ link()
    {
        return chosenLink >= 0 && uint(chosenLink) < graph.links.length() ? graph.links[uint(chosenLink)] : null;
    }

    void onLink(Widget@ w)
    {
        chosenLink = w.tag;
        showLinks();
    }

    void onNewLink(Widget@ w)
    {
        AnimationState@ s = now();
        Widget@ row = w.parent;
        string to = row.child(0).chosenText;
        if (s is null || to.isEmpty())
            return;
        graph.link(w.tag == 1 ? "*" : s.name, to, 0.25f);
        chosenLink = int(graph.links.length()) - 1;
        showLinks();
    }

    void onChange(Widget@ w)
    {
        if (link() !is null)
            link().change = w.value;
        showLinks();
    }

    void onAtEnd(Widget@ w)
    {
        if (link() !is null)
            link().atEnd = w.checked;
    }

    void onWhenValue(Widget@ w)
    {
        if (link() !is null && uint(w.tag) < link().conditions.length() && !clean(w.text).isEmpty())
            link().conditions[uint(w.tag)].value = clean(w.text);
        showValues();
    }

    void onWhenTest(Widget@ w)
    {
        if (link() !is null && uint(w.tag) < link().conditions.length())
            link().conditions[uint(w.tag)].test = w.chosenText;
    }

    void onWhenThan(Widget@ w)
    {
        if (link() !is null && uint(w.tag) < link().conditions.length())
            link().conditions[uint(w.tag)].than = parseFloat(w.text);
    }

    void onWhenRemove(Widget@ w)
    {
        if (link() !is null && uint(w.tag) < link().conditions.length())
            link().conditions.removeAt(uint(w.tag));
        showLinks();
        showValues();
    }

    void onWhenAdd(Widget@ w)
    {
        if (link() !is null)
            link().when("go");
        showLinks();
        showValues();
    }

    void onDeleteLink(Widget@ w)
    {
        if (link() !is null)
            graph.links.removeAt(uint(chosenLink));
        chosenLink = -1;
        showLinks();
        showValues();
    }

    // --- Trying it: the values a game would set ---

    void showValues()
    {
        tryBox.clear();
        tryNames.resize(0);
        trySliders.resize(0);
        for (uint i = 0; i < graph.states.length(); i++)
        {
            note(graph.states[i].by);
            note(graph.states[i].byY);
        }
        for (uint i = 0; i < graph.links.length(); i++)
            for (uint k = 0; k < graph.links[i].conditions.length(); k++)
                note(graph.links[i].conditions[k].value);
        if (tryNames.length() == 0)
            tryBox.paragraph("No values yet: blends and conditions name them.", "small");
        for (uint i = 0; i < tryNames.length(); i++)
        {
            tryBox.label(tryNames[i], "small");
            Widget@ r = tryBox.row(6);
            Widget@ s = r.slider(graph.get(tryNames[i]), -5, 5, WidgetEvent(this.onValue));
            s.step = 0.1f;
            s.tag = int(i);
            s.grow = 1;
            Widget@ t = r.button("Trigger", WidgetEvent(this.onTrigger));
            t.tag = int(i);
            trySliders.insertLast(s);
        }
    }

    void note(const string &in name)
    {
        if (!name.isEmpty() && tryNames.find(name) < 0)
            tryNames.insertLast(name);
    }

    void onValue(Widget@ w)
    {
        if (uint(w.tag) < tryNames.length())
            graph.set(tryNames[uint(w.tag)], w.value);
    }

    void onTrigger(Widget@ w)
    {
        if (uint(w.tag) < tryNames.length())
            graph.trigger(tryNames[uint(w.tag)]);
    }

    // The first values only links use, as true or false: Accept and Alternate pull them.
    string triggerName(uint which)
    {
        uint found = 0;
        for (uint i = 0; i < graph.links.length(); i++)
            for (uint k = 0; k < graph.links[i].conditions.length(); k++)
            {
                AnimationCondition@ c = graph.links[i].conditions[k];
                if (c.test == "!=" && c.than == 0 && !usedByBlend(c.value))
                {
                    if (found == which)
                        return c.value;
                    found++;
                }
            }
        return "";
    }

    bool usedByBlend(const string &in name)
    {
        for (uint i = 0; i < graph.states.length(); i++)
            if (graph.states[i].by == name || graph.states[i].byY == name)
                return true;
        return false;
    }

    void onRun(Widget@ w)
    {
        running = w.checked;
        if (running)
        {
            paused = false;
            playButton.text = "Pause";
            graph.start();
        }
        restart();
    }

    void onPlay(Widget@ w)
    {
        paused = !paused;
        w.text = paused ? "Play" : "Pause";
    }

    void onSpeed(Widget@ w) { speed = w.value; }

    // --- Marks on the chosen state's animation ---

    void onMark(Widget@ w)
    {
        AnimationState@ s = now();
        string name = clean(markField.text);
        if (s is null || name.isEmpty())
            return;
        s.marks.insertLast(figure.animationPhase);
        s.markNames.insertLast(name);
        chosenMark = int(s.marks.length()) - 1;
    }

    void onDeleteMark(Widget@ w)
    {
        AnimationState@ s = now();
        if (s is null || chosenMark < 0 || uint(chosenMark) >= s.marks.length())
            return;
        s.marks.removeAt(uint(chosenMark));
        s.markNames.removeAt(uint(chosenMark));
        chosenMark = -1;
    }

    // --- Files ---

    void onModel(Widget@ w)
    {
        if (w.chosen >= 0 && uint(w.chosen) < models.length() && models[uint(w.chosen)] != modelName)
            openModel(models[uint(w.chosen)]);
    }

    void onSave(Widget@ w)
    {
        if (!named())
            return;
        Ui::toast(Assets::write("own:" + fileName, graph.text()) ? "Saved as " + fileName : "It couldn't be saved");
    }

    void onOpen(Widget@ w)
    {
        if (!named())
            return;
        if (!graph.load("own:" + fileName))
        {
            Ui::toast("There is no graph called " + fileName);
            return;
        }
        graph.start();
        choose(graph.states.length() > 0 ? 0 : -1);
    }

    bool named()
    {
        string name = clean(fileField.text);
        if (name.findLast(".json") != int(name.length()) - 5 || name.length() < 6)
            name += ".json";
        fileName = name;
        fileField.text = name;
        return true;
    }

    // Starts the graph again from where it starts, after a change that would leave it somewhere else.
    void restart()
    {
        if (running)
            graph.start();
    }

    // --- Each frame ---

    void update(float dt)
    {
        array<string>@ dropped = Assets::dropped();
        for (uint i = 0; i < dropped.length(); i++)
        {
            if (isModel(dropped[i]))
                openModel("own:" + dropped[i]);
            else if (lower(dropped[i]).findLast(".json") > 0 && graph.load("own:" + dropped[i]))
            {
                fileName = dropped[i];
                fileField.text = fileName;
                graph.start();
                choose(graph.states.length() > 0 ? 0 : -1);
            }
        }
        if (!arrived && model !is null && model.ready)
        {
            arrived = true;
            for (uint i = 0; i < model.animations; i++)
                animations.insertLast(model.animation(i));
            animationChoice.items(animations.length() > 0 ? animations : array<string> = { "(no animations)" });
            Vec3 low = model.low, top = model.high;
            middle = Vec3(0, (low.y + top.y) * 0.5f, 0);
            far = max(2.0f, model.radius * 3.8f);
            inspect();
            graph.start();
        }
        if (!arrived && model !is null && model.failed)
        {
            arrived = true;
            Ui::toast(modelName + " couldn't be read");
        }

        mouse(dt);
        if (running)
        {
            // The stick, as a game's: a plane's values, and the first triggers.
            for (uint i = 0; i < graph.states.length(); i++)
            {
                AnimationState@ s = graph.states[i];
                if (s.atPlane.length() > 0 && Input::move.length() > 0.2f)
                {
                    float reach = extent(s);
                    graph.set(s.by, Input::move.x * reach);
                    graph.set(s.byY, -Input::move.y * reach);
                    syncSliders();
                    break;
                }
            }
            if (Input::pressed("accept") && !triggerName(0).isEmpty())
                graph.trigger(triggerName(0));
            if (Input::pressed("alternate") && !triggerName(1).isEmpty())
                graph.trigger(triggerName(1));
            graph.update(dt * (paused ? 0 : speed));
            for (uint i = 0; i < graph.heardNow.length(); i++)
                heard(graph.heardNow[i]);
            int at = graph.states.findByRef(graph.find(graph.state));
            if (at >= 0 && at != chosen)
            {
                chosen = at;
                stateList.chosen = at;
            }
        }
        else
            preview();
        if (Input::pressed("fire"))
        {
            runToggle.checked = !runToggle.checked;
            onRun(runToggle);
        }
        // While it runs, the pad is the game's: the stick and buttons drive the graph.
        Ui::navigate = !running;
        figure.animationSpeed = paused ? 0 : speed;
        heardFor = max(0.0f, heardFor - dt);

        // The view goes round the model: the right mouse button, the right stick, or the wheel.
        Vec2 turn = Input::padRight(0);
        around += turn.x * dt * 2;
        high = clamp(high - turn.y * dt, -0.2f, 1.2f);
    }

    void syncSliders()
    {
        for (uint i = 0; i < trySliders.length(); i++)
            trySliders[i].value = graph.get(tryNames[i]);
    }

    // The chosen state played as it is, looping, with the values as they are set.
    float lastPhase = 0;
    void preview()
    {
        AnimationState@ s = now();
        if (s is null || !arrived)
            return;
        if (s.blend.length() == 0)
            figure.animate(s.animation, true, 0.2f);
        else if (s.atPlane.length() > 0)
        {
            figure.animateBlend(s.blend, s.atPlane, 0.2f);
            figure.blendAt = Vec2(graph.get(s.by), graph.get(s.byY));
        }
        else
        {
            figure.animateBlend(s.blend, s.at, 0.2f);
            figure.blendBy = graph.get(s.by);
        }
        // Marks passed are heard here too.
        float phase = figure.animationPhase;
        if (!paused && phase != lastPhase)
            for (uint i = 0; i < s.marks.length(); i++)
            {
                float m = s.marks[i];
                if (phase < lastPhase ? (m > lastPhase || m <= phase) : (m > lastPhase && m <= phase))
                    heard(s.markNames[i]);
            }
        lastPhase = phase;
    }

    void heard(const string &in mark)
    {
        heardText = mark;
        heardFor = 0.6f;
        tick.play(0.3f);
    }

    float extent(AnimationState@ s)
    {
        float most = 0.5f;
        for (uint k = 0; k < s.atPlane.length(); k++)
            most = max(most, max(abs(s.atPlane[k].x), abs(s.atPlane[k].y)));
        for (uint k = 0; k < s.at.length(); k++)
            most = max(most, abs(s.at[k]));
        return most;
    }

    bool inside(Widget@ w, const Vec2 &in p)
    {
        Vec2 a = w.place, s = w.size;
        return w.visible && p.x >= a.x && p.y >= a.y && p.x < a.x + s.x && p.y < a.y + s.y;
    }

    // --- The mouse on what is drawn here ---

    void mouse(float dt)
    {
        if (!Input::hasMouse)
            return;
        Vec2 m = Input::mouse;
        Vec2 moved = m - lastMouse;
        lastMouse = m;
        bool down = Input::mouseDown(0), right = Input::mouseDown(1) || Input::mouseDown(2);
        if (!down && !right)
        {
            held = 0;
            return;
        }
        if (Ui::busy)
            return;
        if (held == 0)
        {
            if (down && inside(graphView, m))
            {
                int box = boxAt(m);
                if (box >= 0)
                {
                    held = 1;
                    heldIndex = box;
                    if (box != chosen)
                        choose(box);
                }
            }
            else if (down && inside(timeline, m))
            {
                AnimationState@ s = now();
                int near = s is null ? -1 : markAt(s, m);
                if (near >= 0)
                {
                    held = 3;
                    heldIndex = near;
                    chosenMark = near;
                }
                else
                    held = 2;
            }
            else if (down && inside(planeView, m) && now() !is null && now().blend.length() > 0)
            {
                int point = pointAt(now(), m);
                held = point >= 0 ? 5 : 4;
                heldIndex = point;
            }
            else if (right && m.x > 360 && m.x < wide - 370 && m.y > 70 && m.y < 520)
                held = 6;
            else
                held = -1;   // on a panel: theirs
        }
        if (held == 1 && uint(heldIndex) < graph.states.length())
            graph.states[uint(heldIndex)].place += moved;
        else if (held == 2)
        {
            paused = true;
            playButton.text = "Play";
            figure.animationPhase = phaseAt(m.x);
        }
        else if (held == 3)
        {
            AnimationState@ s = now();
            if (s !is null && uint(heldIndex) < s.marks.length())
                s.marks[uint(heldIndex)] = phaseAt(m.x);
        }
        else if (held == 4 || held == 5)
            dragPlane(now(), m);
        else if (held == 6)
        {
            around -= moved.x * 0.008f;
            high = clamp(high + moved.y * 0.005f, -0.2f, 1.2f);
        }
    }

    float phaseAt(float x)
    {
        Vec2 a = timeline.place, s = timeline.size;
        return clamp((x - a.x - 14) / max(1.0f, s.x - 28), 0, 1);
    }

    int markAt(AnimationState@ s, const Vec2 &in m)
    {
        Vec2 a = timeline.place, size = timeline.size;
        for (uint i = 0; i < s.marks.length(); i++)
        {
            float x = a.x + 14 + s.marks[i] * (size.x - 28);
            if (abs(m.x - x) < 9 && m.y < a.y + size.y * 0.6f)
                return int(i);
        }
        return -1;
    }

    Vec2 graphOrigin() { return graphView.place + Vec2(6, 6); }

    Vec2 boxSize(AnimationState@ s) { return Vec2(font.measure(s.name).x + 24, 30); }

    int boxAt(const Vec2 &in m)
    {
        for (int i = int(graph.states.length()) - 1; i >= 0; i--)
        {
            AnimationState@ s = graph.states[uint(i)];
            Vec2 p = graphOrigin() + s.place, size = boxSize(s);
            if (m.x >= p.x && m.y >= p.y && m.x < p.x + size.x && m.y < p.y + size.y)
                return i;
        }
        return -1;
    }

    // Where on the plane panel a point of the blend is, and back.
    Vec2 planeMiddle() { return planeView.place + planeView.size * 0.5f; }
    float planeScale(AnimationState@ s) { return (min(planeView.size.x, planeView.size.y) * 0.5f - 22) / extent(s); }

    Vec2 onPlane(AnimationState@ s, uint k)
    {
        Vec2 v = s.atPlane.length() > 0 ? s.atPlane[k] : Vec2(s.at[k], 0);
        return planeMiddle() + Vec2(v.x, -v.y) * planeScale(s);
    }

    int pointAt(AnimationState@ s, const Vec2 &in m)
    {
        for (uint k = 0; k < s.blend.length(); k++)
            if ((onPlane(s, k) - m).length() < 10)
                return int(k);
        return -1;
    }

    void dragPlane(AnimationState@ s, const Vec2 &in m)
    {
        if (s is null || s.blend.length() == 0)
            return;
        Vec2 v = (m - planeMiddle()) / planeScale(s);
        v.y = -v.y;
        if (held == 5 && uint(heldIndex) < s.blend.length())
        {
            // Points snap to tenths.
            v = Vec2(float(int(v.x * 10 + (v.x < 0 ? -0.5f : 0.5f))) / 10, float(int(v.y * 10 + (v.y < 0 ? -0.5f : 0.5f))) / 10);
            if (s.atPlane.length() > 0)
                s.atPlane[uint(heldIndex)] = v;
            else
                s.at[uint(heldIndex)] = v.x;
            return;
        }
        graph.set(s.by, v.x);
        if (s.atPlane.length() > 0)
            graph.set(s.byY, v.y);
        syncSliders();
    }

    // --- Drawing ---

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        wide = c.width;
        // Aimed a little below its middle, so it stands above the timeline.
        Vec3 target = figure.worldPlace + middle - Vec3(0, far * 0.1f, 0);
        Vec3 eye = target + Vec3(sin(around) * cos(high), sin(high), cos(around) * cos(high)) * far;
        // The model sits between the panels: the view looks a little to its right.
        Space::camera(eye, target + Vec3(cos(around), 0, -sin(around)) * (far * 0.04f), 45);
        Space::draw(c);
        AnimationState@ s = now();
        status.text = (running ? "Running: " + graph.state : s is null ? "No state chosen" : "Showing " + s.name)
            + "   " + formatFloat(figure.animationPhase, "", 0, 2) + (heardFor > 0 ? "   heard: " + heardText : "");
        Ui::draw(c);
    }

    void drawTimeline(Canvas@ c, Widget@ w)
    {
        Vec2 a = w.place, size = w.size;
        float x0 = a.x + 14, x1 = a.x + size.x - 14, y = a.y + size.y * 0.62f;
        c.roundRect(a.x, a.y, size.x, size.y, 8, Color(0, 0, 0, 0.3f));
        c.line(x0, y, x1, y, 3, Color(1, 1, 1, 0.35f));
        for (int i = 0; i <= 10; i++)
        {
            float x = x0 + (x1 - x0) * float(i) / 10;
            c.line(x, y - (i % 5 == 0 ? 8 : 4), x, y + (i % 5 == 0 ? 8 : 4), 1, Color(1, 1, 1, 0.4f));
        }
        AnimationState@ s = now();
        if (s !is null)
            for (uint i = 0; i < s.marks.length(); i++)
            {
                float x = x0 + (x1 - x0) * s.marks[i];
                Color tone = int(i) == chosenMark ? Color(1, 0.75f, 0.3f) : Color(0.45f, 0.85f, 1);
                c.triangle(Vec2(x - 7, a.y + 6), Vec2(x + 7, a.y + 6), Vec2(x, a.y + 18), tone, tone, tone);
                c.line(x, a.y + 18, x, y, 2, tone);
                c.text(font, s.markNames[i], x + 8, a.y + 2);
            }
        float p = x0 + (x1 - x0) * figure.animationPhase;
        c.line(p, a.y + 4, p, a.y + size.y - 4, 2, White);
        c.circle(p, y, 6, White);
    }

    void drawGraph(Canvas@ c, Widget@ w)
    {
        Vec2 a = w.place, size = w.size;
        c.roundRect(a.x, a.y, size.x, size.y, 8, Color(0, 0, 0, 0.3f));
        Vec2 any = a + Vec2(size.x - 44, 22);
        bool anyUsed = false;
        for (uint i = 0; i < graph.links.length(); i++)
        {
            AnimationLink@ l = graph.links[i];
            AnimationState@ to = graph.find(l.to);
            if (to is null)
                continue;
            Vec2 end = centre(to);
            Vec2 start;
            if (l.from == "*")
            {
                start = any;
                anyUsed = true;
            }
            else if (graph.find(l.from) !is null)
                start = centre(graph.find(l.from));
            else
                continue;
            // Two ways between the same two are drawn side by side.
            Vec2 along = end - start;
            float length = along.length();
            if (length < 1)
                continue;
            Vec2 way = along / length, side(-way.y, way.x);
            start += side * 5;
            end += side * 5;
            Color tone = int(i) == chosenLink ? Color(1, 0.75f, 0.3f) : l.conditions.length() > 0 ? Color(0.6f, 0.9f, 1, 0.8f) : Color(1, 1, 1, 0.45f);
            c.line(start.x, start.y, end.x, end.y, 2, tone);
            Vec2 tip = start + along * 0.62f;
            c.triangle(tip + way * 7, tip - way * 5 + side * 6, tip - way * 5 - side * 6, tone, tone, tone);
        }
        if (anyUsed)
        {
            c.roundRect(any.x - 26, any.y - 13, 52, 26, 10, Color(1, 0.75f, 0.3f, 0.35f));
            c.text(font, "any", any.x - 14, any.y - 11);
        }
        for (uint i = 0; i < graph.states.length(); i++)
        {
            AnimationState@ s = graph.states[i];
            Vec2 p = graphOrigin() + s.place, box = boxSize(s);
            bool here = running && graph.state == s.name;
            Color fill = here ? Color(1, 0.62f, 0.25f, 0.9f) : s.blend.length() > 0 ? Color(0.22f, 0.32f, 0.45f, 0.95f) : Color(0.22f, 0.26f, 0.34f, 0.95f);
            c.roundRect(p.x, p.y, box.x, box.y, 10, fill);
            c.text(font, s.name, p.x + 12, p.y + 5);
            if (int(i) == chosen)
            {
                c.line(p.x, p.y + box.y + 2, p.x + box.x, p.y + box.y + 2, 2, White);
            }
            if (graph.first == s.name)
                c.circle(p.x - 6, p.y + box.y * 0.5f, 4, Color(0.5f, 1, 0.6f));
        }
    }

    Vec2 centre(AnimationState@ s) { return graphOrigin() + s.place + boxSize(s) * 0.5f; }

    void drawPlane(Canvas@ c, Widget@ w)
    {
        Vec2 a = w.place, size = w.size;
        c.roundRect(a.x, a.y, size.x, size.y, 8, Color(0, 0, 0, 0.3f));
        AnimationState@ s = now();
        if (s is null || s.blend.length() == 0)
        {
            c.text(font, "Choose a blend", a.x + 12, a.y + 10);
            return;
        }
        Vec2 m = planeMiddle();
        bool plane = s.atPlane.length() > 0;
        c.line(a.x + 10, m.y, a.x + size.x - 10, m.y, 1, Color(1, 1, 1, 0.3f));
        if (plane)
            c.line(m.x, a.y + 10, m.x, a.y + size.y - 10, 1, Color(1, 1, 1, 0.3f));
        for (uint k = 0; k < s.blend.length(); k++)
        {
            Vec2 p = onPlane(s, k);
            Color tone = hsv(0.08f + float(k) * 0.12f, 0.7f, 0.95f);
            c.circle(p.x, p.y, 6, tone);
            // Beside it, or under it when it is on the line across, where others may be close.
            Vec2 v = plane ? s.atPlane[k] : Vec2(s.at[k], 0);
            bool across = abs(v.y) < 0.01f && abs(v.x) > 0.01f;
            float wide = font.measure(s.blend[k]).x;
            if (across || !plane)
                c.text(font, s.blend[k], p.x - wide * 0.5f, p.y + (k % 2 == 0 ? 8 : -26));
            else
                c.text(font, s.blend[k], p.x + 8, p.y - 10);
        }
        float scale = planeScale(s);
        Vec2 at = m + Vec2(graph.get(s.by), plane ? -graph.get(s.byY) : 0) * scale;
        c.ring(clamp(at.x, a.x + 8, a.x + size.x - 8), clamp(at.y, a.y + 8, a.y + size.y - 8), 9, 3, White);
        c.text(font, plane ? s.by + ", " + s.byY : s.by, a.x + 10, a.y + size.y - 24);
    }
}
