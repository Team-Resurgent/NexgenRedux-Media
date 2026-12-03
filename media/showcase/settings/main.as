// Volumes, bindings, whether the stick can move a pointer, whether pads rumble, and where rooms meet on the internet; on a
// touch device the on-screen pad's size, how much of it shows, and its clicks too. The engine keeps them between runs.

class SettingsScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 26);
    Font@ small = Assets::font("engine:freesans.sfn", 20);
    Font@ big = Assets::font("engine:freesans.sfn", 40);
    Sound@ move = Assets::sound("shared:sound/move.wav");
    Sound@ accept = Assets::sound("shared:sound/accept.wav");
    array<string> actions = { "up", "down", "left", "right", "accept", "cancel", "fire", "alternate" };
    array<string> volumes = { "Everything", "Effects", "Music" };
    uint chosen = 0;
    bool waiting = false;

    Widget@ placeField;

    // The on-screen pad's rows, after the volumes, only where there is one.
    uint touchRows() { return Input::touchDevice ? 3 : 0; }
    uint firstAction() { return 3 + touchRows(); }
    uint rows() { return firstAction() + actions.length() + 4; }
    float rowHeight() { return touchRows() > 0 ? 31.0f : 40.0f; }
    uint pointerRow() { return rows() - 4; }
    uint rumbleRow() { return rows() - 3; }
    uint meetingRow() { return rows() - 2; }

    // Typed in front of everything, with a keyboard or the one on the screen.
    void editMeeting()
    {
        Widget@ popup = Ui::popup();
        popup.label("Meeting place", "heading");
        popup.label("Where rooms meet on the internet: a name or address, and :port if it isn't 27300. Empty for this network only.");
        @placeField = popup.field(Net::meetingPlace, "games.example.com");
        popup.button("Done", WidgetEvent(this.onMeetingDone));
        placeField.focus();
    }

    void onMeetingDone(Widget@ w)
    {
        Net::meetingPlace = placeField.text;
        w.parent.close();
        accept.play(0.7f);
    }

    float volume(uint i)
    {
        if (i == 0) return Audio::masterVolume;
        return Audio::volume(i == 1 ? BusEffects : BusMusic);
    }

    void setVolume(uint i, float v)
    {
        v = clamp(v, 0, 1);
        if (i == 0) Audio::masterVolume = v;
        else Audio::setVolume(i == 1 ? BusEffects : BusMusic, v);
        move.play(0.8f);
    }

    void update(float dt)
    {
        if (Ui::busy)
            return;
        if (waiting)
        {
            if (!Input::listening)
            {
                waiting = false;
                accept.play(0.7f);
            }
            return;
        }
        if (Input::repeated("up")) { chosen = chosen == 0 ? rows() - 1 : chosen - 1; move.play(0.5f); }
        if (Input::repeated("down")) { chosen = (chosen + 1) % rows(); move.play(0.5f); }
        if (chosen == pointerRow() && (Input::pressed("accept") || Input::pressed("left") || Input::pressed("right")))
        {
            Input::stickPointer = !Input::stickPointer;
            accept.play(0.7f);
        }
        else if (chosen == rumbleRow() && (Input::pressed("accept") || Input::pressed("left") || Input::pressed("right")))
        {
            Input::rumbleOn = !Input::rumbleOn;
            accept.play(0.7f);
            // So that it can be felt what it is.
            Input::rumble(0.6f, 0.25f);
        }
        else if (chosen == meetingRow() && Input::pressed("accept"))
        {
            editMeeting();
            accept.play(0.7f);
        }
        else if (chosen < 3)
        {
            if (Input::repeated("left")) setVolume(chosen, volume(chosen) - 0.05f);
            if (Input::repeated("right")) setVolume(chosen, volume(chosen) + 0.05f);
        }
        else if (touchRows() > 0 && (chosen == 3 || chosen == 4))
        {
            // Size, 0.75 to 1.5, or how much shows, 0.2 to 1: seen as it changes.
            float step = Input::repeated("left") ? -0.05f : Input::repeated("right") ? 0.05f : 0;
            if (step != 0)
            {
                if (chosen == 3) Input::touchPadSize = Input::touchPadSize + step;
                else Input::touchPadOpacity = Input::touchPadOpacity + step;
                move.play(0.5f);
            }
        }
        else if (chosen == 5 && touchRows() > 0 && (Input::pressed("accept") || Input::pressed("left") || Input::pressed("right")))
        {
            Input::touchClicks = !Input::touchClicks;
            accept.play(0.7f);
        }
        else if (Input::pressed("accept"))
        {
            if (chosen == rows() - 1)
                Input::resetBindings();
            else
            {
                Input::listen(actions[chosen - firstAction()]);
                waiting = true;
            }
            accept.play(0.7f);
        }
    }

    void draw(Canvas@ c)
    {
        c.design(1280, 720);
        c.gradient(0, 0, 1280, 720, Color(0.08f, 0.09f, 0.13f), Color(0.04f, 0.04f, 0.06f));
        c.text(big, "Settings", 80, 26);
        for (uint i = 0; i < rows(); i++)
        {
            float y = 90 + float(i) * rowHeight() + (i >= 3 ? 12.0f : 0.0f) + (i >= firstAction() && touchRows() > 0 ? 12.0f : 0.0f);
            // Centred on the text's capitals, which are about 14.5 below where its line starts.
            float bar = touchRows() > 0 ? rowHeight() - 1 : 37.0f;
            if (i == chosen) c.roundRect(60, y + 14.5f - bar * 0.5f, 1160, bar, 10, Color(0.2f, 0.28f, 0.44f));
            if (i < 3)
            {
                c.text(font, volumes[i], 80, y);
                c.roundRect(420, y + 10, 600, 12, 6, Color(0.17f, 0.19f, 0.27f));
                float w = 600 * volume(i);
                c.roundRect(420, y + 10, w < 12 ? 12 : w, 12, 6, Orange);
                c.circle(420 + w, y + 16, 12, White);
                c.text(font, formatInt(int(volume(i) * 100 + 0.5f)) + "%", 1190, y, White, AlignRight);
            }
            else if (i < firstAction())
            {
                array<string> names = { "Touch pad size", "Touch pad shows", "Clicks" };
                c.text(font, names[i - 3], 80, y);
                if (i == 5)
                    c.text(font, Input::touchClicks ? "Felt as the pad is pressed, or something tapped" : "Off", 420, y, Color(0.75f, 0.85f, 1));
                else
                {
                    float v = i == 3 ? (Input::touchPadSize - 0.75f) / 0.75f : (Input::touchPadOpacity - 0.2f) / 0.8f;
                    c.roundRect(420, y + 10, 600, 12, 6, Color(0.17f, 0.19f, 0.27f));
                    float w = 600 * v;
                    c.roundRect(420, y + 10, w < 12 ? 12 : w, 12, 6, Orange);
                    c.circle(420 + w, y + 16, 12, White);
                    float shown = i == 3 ? Input::touchPadSize : Input::touchPadOpacity;
                    c.text(font, formatInt(int(shown * 100 + 0.5f)) + "%", 1190, y, White, AlignRight);
                }
            }
            else if (i == rows() - 1)
                c.text(font, "Put the controls back", 80, y, Yellow);
            else if (i == meetingRow())
            {
                c.text(font, "Meeting place", 80, y);
                c.text(font, Net::meetingPlace == "" ? "None: this network only" : Net::meetingPlace, 420, y, Color(0.75f, 0.85f, 1));
            }
            else if (i == rumbleRow())
            {
                c.text(font, "Rumble", 80, y);
                c.text(font, Input::rumbleOn ? "Pads shake when something happens" : "Off", 420, y, Color(0.75f, 0.85f, 1));
            }
            else if (i == pointerRow())
            {
                c.text(font, "Pointer", 80, y);
                c.text(font, Input::stickPointer ? "The stick moves it, where a screen has one" : "Only a mouse moves it", 420, y, Color(0.75f, 0.85f, 1));
            }
            else
            {
                string action = actions[i - firstAction()];
                c.text(font, action, 80, y);
                if (waiting && i == chosen)
                    c.text(font, "press a key or button...", 420, y, fade(Yellow, 0.6f + 0.4f * sin(App::time * 8)));
                else
                {
                    c.text(font, Input::keys(action), 420, y, Color(0.75f, 0.85f, 1));
                    c.text(font, Input::buttons(action), 820, y, Color(0.7f, 0.95f, 0.75f));
                }
            }
        }
        c.text(small, "Escape, Start, or holding Back always open the menu, whatever is set here.", 640, 686, Gray, AlignCenter);
        Ui::draw(c);
    }
}
