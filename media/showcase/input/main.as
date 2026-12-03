// Everything that is pressed, on every device: actions, pads, the mouse's five buttons and its wheel both ways, keys as
// they go down and up, gestures on a touch screen, the original Xbox's DVD remote; and all of it recorded and replayed.

class InputScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 24);
    Font@ small = Assets::font("engine:freesans.sfn", 18);
    array<string> actions = { "up", "down", "left", "right", "accept", "cancel", "fire", "alternate" };
    array<string> buttons = { "Up", "Down", "Left", "Right", "Start", "Back", "LS", "RS", "A", "B", "X", "Y", "LB", "RB" };
    array<float> glow(8);
    array<Vec2> trail;
    array<string> keyNames = { "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z",
                               "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "Up", "Down", "Left", "Right", "Space", "Enter", "Escape", "Tab", "Backspace", "Shift", "Control" };
    array<string> remoteNames = { "up", "down", "left", "right", "select", "back", "menu", "title", "info", "display", "play", "pause", "stop", "reverse", "forward",
                                  "skip back", "skip on", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9" };
    string keys = "";
    string gesture = "";
    float gestureFor = 0;
    float across = 0;
    string recording = "";
    string status = "R records, S stops, P plays it back";

    // The touches are shown here as they are, not taken by a pad drawn over them.
    void onEnter() { Input::touchPad = TouchPadOff; }

    void update(float dt)
    {
        for (uint i = 0; i < actions.length(); i++)
        {
            glow[i] = clamp(glow[i] - dt * 2, 0, 1);
            if (Input::pressed(actions[i]))
                glow[i] = 1;
        }
        // Keys as they go down and up, the last few.
        for (uint i = 0; i < keyNames.length(); i++)
        {
            if (Input::keyPressed(keyNames[i])) keys = keyNames[i] + " down   " + keys;
            if (Input::keyReleased(keyNames[i])) keys = keyNames[i] + " up   " + keys;
        }
        if (keys.length() > 90) keys = keys.substr(0, 90);
        across = clamp(across * 0.9f + Input::wheelAcross, -4, 4);
        // Gestures, each said for a moment.
        gestureFor -= dt;
        Vec2 swipe = Input::swiped;
        if (Input::doubleTapped) say("double tap");
        else if (Input::tapped) say("tap at " + formatInt(int(Input::tapPlace.x)) + ", " + formatInt(int(Input::tapPlace.y)));
        if (Input::longPressed) say("long press");
        if (swipe.length() > 0) say("swipe " + (abs(swipe.x) > abs(swipe.y) ? (swipe.x > 0 ? "right" : "left") : (swipe.y > 0 ? "down" : "up")));
        if (abs(Input::pinch - 1) > 0.002f || abs(Input::twist) > 0.1f) say("pinch " + formatFloat(Input::pinch, "", 0, 2) + ", twist " + formatFloat(Input::twist, "", 0, 1));
        // Recording what every device does, and playing it back.
        if (!Input::replaying)
        {
            if (Input::keyPressed("R") && !Input::recording) { Input::record(); status = "Recording: do anything, then S"; }
            else if (Input::keyPressed("S") && Input::recording) { recording = Input::stopRecording(); status = "Kept " + formatInt(recording.length()) + " bytes: P plays it back"; }
            else if (Input::keyPressed("P") && recording.length() > 0 && Input::replay(recording)) status = "Playing it back: the devices do what they did";
        }
        else if (status.findFirst("Playing") < 0) status = "Playing it back";
        if (!Input::replaying && status.findFirst("Playing") == 0) status = "Played back: P again, or R for another";
        if (Input::hasMouse)
        {
            trail.insertLast(Input::mouse);
            if (trail.length() > 24)
                trail.removeAt(0);
        }
    }

    void say(const string &in what)
    {
        gesture = what;
        gestureFor = 1.5f;
    }

    void light(Canvas@ c, float x, float y, float w, const string &in label, bool on, float after)
    {
        Color off(0.13f, 0.15f, 0.22f);
        Color color = on ? Green : Color(lerp(off.r, 0.3f, after), lerp(off.g, 0.5f, after), lerp(off.b, 0.4f, after));
        c.roundRect(x, y, w, 48, 10, color);
        c.text(small, label, x + w / 2, y + 13, on ? Black : White, AlignCenter);
    }

    void stick(Canvas@ c, float x, float y, const Vec2 &in at)
    {
        c.ring(x, y, 42, 3, Gray);
        c.circle(x + at.x * 32, y - at.y * 32, 14, at.dot(at) > 0 ? Green : Color(0.3f, 0.34f, 0.44f));
    }

    void pad(Canvas@ c, uint index, float x, float y)
    {
        bool on = Input::padConnected(index);
        c.roundRect(x, y, 590, 200, 14, Color(0.09f, 0.11f, 0.17f));
        c.text(small, "Gamepad " + formatInt(index + 1) + (on ? "" : "  (not connected)"), x + 16, y + 10, on ? White : Gray);
        if (!on)
            return;
        stick(c, x + 66, y + 96, Input::padLeft(index));
        stick(c, x + 176, y + 96, Input::padRight(index));
        Vec2 triggers = Input::padTriggers(index);
        c.rect(x + 30, y + 160, 180, 10, Color(0.15f, 0.18f, 0.26f));
        c.rect(x + 30, y + 160, 180 * triggers.x, 10, Orange);
        c.rect(x + 30, y + 178, 180, 10, Color(0.15f, 0.18f, 0.26f));
        c.rect(x + 30, y + 178, 180 * triggers.y, 10, Orange);
        for (uint b = 0; b < buttons.length(); b++)
        {
            bool down = Input::padButton(index, b);
            float bx = x + 240 + float(b % 5) * 68;
            float by = y + 44 + float(b / 5) * 50;
            c.roundRect(bx, by, 62, 42, 8, down ? Green : Color(0.15f, 0.18f, 0.26f));
            c.text(small, buttons[b], bx + 31, by + 10, down ? Black : White, AlignCenter);
        }
    }

    void draw(Canvas@ c)
    {
        c.design(1280, 720);
        c.rect(0, 0, 1280, 720, Color(0.05f, 0.06f, 0.1f));
        c.text(font, "Actions, from any device", 40, 20, Color(0.7f, 0.76f, 0.86f));
        for (uint i = 0; i < actions.length(); i++)
            light(c, 40 + float(i) * 122, 60, 112, actions[i], Input::held(actions[i]), glow[i]);

        c.roundRect(1040, 20, 200, 110, 12, Color(0.09f, 0.11f, 0.17f));
        Vec2 move = Input::move;
        c.ring(1140, 75, 46, 2, Gray);
        c.line(1140, 75, 1140 + move.x * 44, 75 + move.y * 44, 4, Blue);
        c.circle(1140 + move.x * 44, 75 + move.y * 44, 8, Blue);

        pad(c, 0, 40, 150);
        pad(c, 1, 650, 150);
        pad(c, 2, 40, 366);
        pad(c, 3, 650, 366);

        c.text(font, "Mouse", 40, 590, Color(0.7f, 0.76f, 0.86f));
        array<string> mice = { "L", "R", "M", "<", ">" };
        for (uint i = 0; i < 5; i++)
        {
            c.roundRect(130 + float(i) * 56, 586, 48, 40, 8, Input::mouseDown(i) ? Green : Color(0.15f, 0.18f, 0.26f));
            c.text(small, mice[i], 154 + float(i) * 56, 596, Input::mouseDown(i) ? Black : Gray, AlignCenter);
        }
        c.roundRect(420, 600, 120, 12, 6, Color(0.15f, 0.18f, 0.26f));
        c.circle(480 + across * 14, 606, 9, abs(across) > 0.05f ? Yellow : Gray);
        c.text(small, "wheel across", 480, 616, Gray, AlignCenter);
        c.text(small, "Keys: " + (keys.length() > 0 ? keys : "press any"), 580, 590, Gray);
        string remote = "";
        for (uint i = 0; i < remoteNames.length(); i++)
            if (Input::remote(remoteNames[i])) remote = remoteNames[i];
        c.text(small, "Touch: " + (gestureFor > 0 ? gesture : "tap, swipe, hold, pinch or twist") + "     Remote: " + (remote.length() > 0 ? remote : "-"), 580, 618, Gray);
        c.text(small, status, 40, 640, Input::recording ? Red : Input::replaying ? Green : Color(0.7f, 0.76f, 0.86f));
        for (uint i = 0; i < trail.length(); i++)
            c.circle(trail[i].x, trail[i].y, 2 + float(i) * 0.4f, fade(Yellow, float(i) / 24));
        c.text(small, "Last used: " + (Input::usingPad ? "gamepad" : "keyboard or mouse") + ".   Start, Escape, or holding Back opens the menu.", 40, 672, Gray);
    }
}
