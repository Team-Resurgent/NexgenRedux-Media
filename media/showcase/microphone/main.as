// The microphone: how loud it is now, what it has heard as a line going by, and, holding Accept, a few seconds kept
// and played back as they were, high or low. Up and down choose which microphone, as a game's own settings might.

class MicrophoneScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 24);
    Font@ big = Assets::font("engine:freesans.sfn", 34);
    bool there = false;
    array<float> line(400);      // the loudest of each small part of the last few seconds
    uint lineAt = 0;
    float part = 0;
    uint partCount = 0;
    array<Samples@> kept;
    uint keptFrames = 0;
    bool keeping = false;
    array<string> voices = { "as it was", "high", "low" };
    array<float> pitches = { 1, 1.6f, 0.65f };
    uint voice = 0;
    string said = "Hold Accept, or the mouse button, to keep what it hears";
    array<string> microphones;
    int which = -1;   // -1: the system's own

    void onEnter()
    {
        microphones = Microphone::devices();
        there = Microphone::listen();
    }

    void onLeave()
    {
        Microphone::stop();
    }

    float retry = 0;

    void update(float dt)
    {
        // Where the player is asked first (a phone), it is heard once they say yes.
        if (!there && (retry += dt) > 1)
        {
            retry = 0;
            there = Microphone::listen();
        }
        if (Input::pressed("left")) voice = (voice + voices.length() - 1) % voices.length();
        if (Input::pressed("right")) voice = (voice + 1) % voices.length();
        // Which microphone: the system's own, then each there is, round and round.
        int count = int(microphones.length());
        if (count > 0 && (Input::pressed("down") || Input::pressed("up")))
        {
            which += Input::pressed("down") ? 1 : -1;
            which = which < -1 ? count - 1 : which >= count ? -1 : which;
            Microphone::device = which < 0 ? "" : microphones[which];
        }
        bool holding = Input::held("accept") || Input::mouseDown(0);
        Samples@ heard = Microphone::heard();
        if (heard !is null)
        {
            // The line: the loudest of each 120th of a second.
            uint each = Microphone::rate / 120;
            for (uint i = 0; i < heard.frames; i++)
            {
                part = max(part, abs(heard.get(i)));
                if (++partCount >= each)
                {
                    line[lineAt] = part;
                    lineAt = (lineAt + 1) % line.length();
                    part = 0;
                    partCount = 0;
                }
            }
            if (holding && keptFrames < Microphone::rate * 8)
            {
                kept.insertLast(heard);
                keptFrames += heard.frames;
            }
        }
        if (holding && !keeping)
        {
            kept.resize(0);
            keptFrames = 0;
            said = "Keeping what it hears: let go to hear it back";
        }
        if (!holding && keeping && keptFrames > 0)
        {
            // All of it as one, and played back.
            Samples@ all = Samples(keptFrames, Microphone::rate, 1);
            uint at = 0;
            for (uint k = 0; k < kept.length(); k++)
            {
                for (uint i = 0; i < kept[k].frames; i++)
                    all.set(at++, kept[k].get(i));
            }
            all.play(1, 0, pitches[voice]);
            said = "Played back " + voices[voice] + ": " + formatFloat(float(keptFrames) / float(Microphone::rate), "", 0, 1) + " seconds";
        }
        keeping = holding;
    }

    void draw(Canvas@ c)
    {
        c.design(1280, 720);
        c.gradient(0, 0, 1280, 720, Color(0.06f, 0.08f, 0.13f), Color(0.02f, 0.03f, 0.06f));
        c.text(big, "Microphone", 60, 50, White);
        if (!there)
        {
            c.text(font, "No microphone, or not allowed: plug one in, allow it on a phone, or a Communicator on an original Xbox.", 60, 140, Gray);
            return;
        }
        float level = Microphone::level;
        c.roundRect(60, 140, 1160, 36, 18, Color(0.12f, 0.15f, 0.22f));
        c.roundRect(60, 140, max(36, 1160 * min(level * 2, 1)), 36, 18, level > 0.4f ? Red : level > 0.15f ? Yellow : Green);
        c.text(font, "How loud it is now", 60, 190, Gray);
        // What it heard, the last few seconds, the newest at the right. With a pad drawn on the screen, shorter, and the
        // words above its Back and Start and clear of its d-pad.
        bool pad = Input::touchPadShown;
        float high = pad ? 230 : 300, below = pad ? 70 : 0, left = pad ? 210 : 60;
        c.roundRect(60, 240, 1160, high, 16, Color(0.08f, 0.1f, 0.16f));
        for (uint i = 0; i < line.length(); i++)
        {
            float v = line[(lineAt + i) % line.length()];
            float h = max(2, v * (high - 20));
            c.rect(70 + float(i) * 2.85f, 240 + high / 2 - h / 2, 2, h, keeping ? Red : Color(0.4f, 0.8f, 1));
        }
        c.text(font, said, left, 570 - below, keeping ? Red : White);
        c.text(font, "Played back: " + voices[voice] + "     Left, right: another", left, 615 - below - (pad ? 5 : 0), Gray);
        c.text(font, "Listening to: " + (which < 0 ? "the system's own" : microphones[which]) + (microphones.length() > 0 ? "     Up, down: another" : ""), left, 660 - below - (pad ? 10 : 0), Gray);
    }
}
