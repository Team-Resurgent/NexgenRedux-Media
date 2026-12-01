// The Xbox 360 as the system has it: who is signed in, their pictures, what pads are in, its drives and the guide.
// Accept shows its own keyboard, Alternate its own message box; what comes back is shown. Nothing is written.

class Xbox360Screen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ small = Assets::font("engine:freesans.sfn", 18);
    array<string> lines;
    array<Texture@> pictures(4);
    string said = "Accept: the system's keyboard   Alternate: its message box";
    int waiting = 0;   // 1 the keyboard, 2 the message
    float refresh = 0;
    bool kinect = false;

    void onEnter()
    {
        if (Xbox360::available)
            Xbox360::mount("hdd", "\\Device\\Harddisk0\\Partition1");
        read();
    }

    void read()
    {
        lines.resize(0);
        if (!Xbox360::available)
        {
            lines.insertLast("Not an Xbox 360: there is nothing to read here.");
            return;
        }
        lines.insertLast("Kernel " + Xbox360::kernel + ", " + Xbox360::region + ", " + Xbox360::video);
        lines.insertLast("Processor " + Xbox360::cpuTemperature + " C, graphics " + Xbox360::gpuTemperature + " C");
        for (uint p = 0; p < 4; p++)
        {
            string who = Xbox360::signedIn(p) ? Xbox360::playerName(p) : "nobody";
            int kind = Xbox360::padKind(p);
            array<string> kinds = { "", "controller", "wheel", "arcade stick", "flight stick", "dance pad", "guitar", "", "drums" };
            string pad = kind < 0 ? "no pad" : uint(kind) < kinds.length() && kinds[kind] != "" ? kinds[kind] : "pad kind " + kind;
            lines.insertLast("Player " + (p + 1) + ": " + who + ", " + pad);
            if (pictures[p] is null && Xbox360::signedIn(p))
            {
                Pixels@ face = Xbox360::playerPicture(p);
                if (face !is null)
                    @pictures[p] = face.texture;
            }
        }
        uint size = Xbox360::driveSize("hdd");
        lines.insertLast(size > 0 ? "Hard disk: " + Xbox360::driveFree("hdd") + " of " + size + " MB free, " + Xbox360::folders("hdd:\\").length() + " folders at its top" : "No hard disk");
        // LZX, there and back; the first player's invert-Y setting, by the SDK's own id; the Kinect's bodies.
        string text = "";
        for (uint i = 0; i < 40; i++)
            text += "Nexgen on the Xbox 360, squeezed as its packages are. ";
        string squeezed = Xbox360::compress(text);
        bool back = Xbox360::decompress(squeezed, text.length()) == text;
        lines.insertLast("LZX: " + text.length() + " bytes to " + squeezed.length() + (back ? ", and back the same" : ", and not back"));
        uint kind;
        string invert = Xbox360::profileSetting(0, 0x10040002, kind);   // XPROFILE_GAMER_YAXIS_INVERSION
        lines.insertLast(invert.length() == 4 ? "Player 1 turns with the Y axis " + (invert[0] != 0 ? "inverted" : "as it is") : "No profile to read");
        if (!kinect)
            kinect = Xbox360::startKinect();
        uint bodies = kinect ? Xbox360::readKinect() : 0;
        lines.insertLast(!kinect ? "No Kinect" : "Kinect: " + (bodies == 0 ? "nobody in view" : "following bodies " + bodies));
        lines.insertLast("Guide " + (Xbox360::guideOpen ? "open" : "closed") + ", their own music " + (Xbox360::playerMusic ? "playing" : "not playing") + ", storage changed " +
                         Xbox360::storageChanges + " times");
    }

    void update(float dt)
    {
        refresh += dt;
        if (refresh > 1)
        {
            refresh = 0;
            read();
        }
        if (waiting != 0 && Xbox360::asked != 0)
        {
            if (Xbox360::asked == 2)
                said = "Cancelled";
            else
                said = waiting == 1 ? "Typed: " + Xbox360::answer : "Chose button " + (Xbox360::choice + 1);
            waiting = 0;
        }
        if (waiting == 0 && Input::pressed("accept") && Xbox360::askText("Your name", "As it will be shown", "Nexgen", 24))
            waiting = 1;
        if (waiting == 0 && Input::pressed("alternate"))
        {
            array<string> buttons = { "Yes", "No", "Maybe" };
            if (Xbox360::askChoice("A question", "Is this the system's own message box?", buttons))
                waiting = 2;
        }
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        c.rect(0, 0, c.width, 720, Color(0.05f, 0.08f, 0.06f));
        c.text(font, "This Xbox 360", 40, 36);
        for (uint i = 0; i < lines.length(); i++)
            c.text(small, lines[i], 40, 90 + float(i) * 32);
        for (uint p = 0; p < 4; p++)
        {
            if (pictures[p] !is null)
                c.image(pictures[p], 1100, 154 + float(p) * 32 - 4, 28, 28);
        }
        c.text(small, said, 40, 660, Color(0.7f, 0.85f, 0.7f));
    }
}
