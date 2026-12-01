// What a computer's own system does for a game: its dialogs to open and save a file, its notices, its voice, keeping
// the screen on, what was given on the command line, and how full the pads' batteries are. Nothing happens until a
// key is pressed.

class DesktopScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ small = Assets::font("engine:freesans.sfn", 18);
    string said = "";

    void update(float dt)
    {
        if (Input::pressed("accept"))
        {
            string name = System::chooseFile("Open a picture", "png;jpg;bmp");
            if (name == "")
                said = "Nothing was chosen";
            else
            {
                Pixels@ p = Assets::pixels(name);
                said = "Brought in as " + name + (p !is null ? ", " + p.width + " by " + p.height : "");
            }
        }
        if (Input::pressed("alternate"))
        {
            string name = System::chooseFile("Save a note", "txt", true, "note.txt");
            said = name == "" ? "Nothing was chosen" : System::writeChosen("Written by Nexgen at " + System::clock() + "\n") ? "Saved as " + name : "It couldn't be written";
        }
        if (Input::pressed("fire"))
            said = System::notify("Nexgen", "A notice from the Desktop screen") ? "A notice was sent" : "There is no way to send one here";
        if (Input::pressed("cancel"))
            said = System::say("Hello from Nexgen.") ? "Said aloud" : "There is no voice here";
        if (Input::pressed("menu"))
        {
            System::keepAwake = !System::keepAwake;
            said = System::keepAwake ? "Keeping the screen on" : "The screen may sleep again";
        }
    }

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        c.rect(0, 0, c.width, 720, Color(0.07f, 0.07f, 0.1f));
        c.text(font, "The system's own", 40, 36);
        array<string> lines = {
            "Accept: open a picture with the system's dialog",
            "Alternate: save a note where you choose",
            "Fire: a notice from the system",
            "Cancel: say something aloud",
            "Menu: keep the screen on " + (System::keepAwake ? "(on)" : "(off)") };
        for (uint i = 0; i < lines.length(); i++)
            c.text(small, lines[i], 40, 96 + float(i) * 32);
        array<string>@ args = System::arguments;
        string given = "Given after --:";
        for (uint i = 0; i < args.length(); i++)
            given += " " + args[i];
        c.text(small, args.length() == 0 ? "Nothing given after -- on the command line" : given, 40, 290);
        string batteries = "Pad batteries:";
        for (uint p = 0; p < 4; p++)
        {
            int b = Input::padBattery(p);
            if (b >= 0)
                batteries += " " + (p + 1) + " at " + b + "%";
        }
        c.text(small, batteries == "Pad batteries:" ? "No pad with a battery" : batteries, 40, 322);
        c.text(font, said, 40, 400, Color(0.75f, 0.85f, 1));
    }
}
