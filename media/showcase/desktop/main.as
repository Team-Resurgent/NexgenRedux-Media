// What a computer's own system does for a game: its dialogs to open a file or a folder and to save one, its notices,
// its voice, keeping the screen on, what was given on the command line, and how full the pads' batteries are. Each
// card does its thing when it is pressed, and says what came of it.

#include "shared:machine.as"

class DesktopScreen : Screen
{
    void onEnter()
    {
        Widget@ body = machinePage("Desktop", "What " + App::platform + " itself does for a game, through System and Input");

        Widget@ grid = machineSection(body, "Try each");
        machineAction(grid, "Open a file", "The system's dialog: it comes in as the player's own", Blue, WidgetEvent(this.open), "opened");
        machineAction(grid, "Open a folder", "Each file in it comes in as the player's own", Color(0.35f, 0.85f, 0.85f), WidgetEvent(this.openFolder), "folder");
        machineAction(grid, "Save a file", "Written where the player chose, and nowhere else", Green, WidgetEvent(this.save), "saved");
        machineAction(grid, "A notice", "Shown by the system, outside the window", Orange, WidgetEvent(this.notice), "notice");
        machineAction(grid, "Speak", "The system's own voice", Purple, WidgetEvent(this.speak), "spoke");
        machineAction(grid, "Keep awake", "The screen stays on, for a film or a wait", Yellow, WidgetEvent(this.awake), "awake");
        machineAction(grid, "Trigger rumble", "A kick in each trigger, as an Xbox One pad has", Red, WidgetEvent(this.triggers), "triggers");
        machinePut("awake", "Off");

        @grid = machineSection(body, "This machine", White, 380);
        Widget@ card = machineCard(grid, "Command line", Gray);
        machineLine(card, "given");
        @card = machineCard(grid, "Pad batteries", Green);
        for (uint p = 0; p < 4; p++)
        {
            machineMeterFact(card, "Pad " + (p + 1), "battery" + p);
        }
        machineLine(card, "", "A pad on a cable, or none, shows as -", "label");

        machineFooter(Input::usingPad ? "A  try it     Hold Back  menu" : "Enter  try it     Arrows  move     Escape  menu");
        body.focus();
        read();
    }

    void open(Widget@ w)
    {
        string name = System::chooseFile("Open a picture", "png;jpg;bmp");
        Pixels@ p = name == "" ? null : Assets::pixels(name);
        machinePut("opened", name == "" ? "Nothing was chosen" : name + (p !is null ? ", " + p.width + " by " + p.height : ""));
    }

    void openFolder(Widget@ w)
    {
        array<string>@ names = System::chooseFolder("Open a folder");
        string first = "";
        for (uint i = 0; i < names.length() && i < 3; i++)
            first += (i > 0 ? ", " : ": ") + names[i].substr(4);
        machinePut("folder", names.length() == 0 ? "Nothing was chosen, or it was empty" : names.length() + " files" + first + (names.length() > 3 ? "..." : ""));
    }

    void save(Widget@ w)
    {
        string name = System::chooseFile("Save a note", "txt", true, "note.txt");
        machinePut("saved", name == "" ? "Nothing was chosen" : System::writeChosen("Written by Nexgen at " + System::clock() + "\n") ? "Saved as " + name : "It couldn't be written");
    }

    void notice(Widget@ w) { machinePut("notice", System::notify("Nexgen", "A notice from the Desktop screen") ? "Sent" : "There is no way to send one here"); }
    void speak(Widget@ w) { machinePut("spoke", System::say("Hello from Nexgen.") ? "Said aloud" : "There is no voice here"); }

    void triggers(Widget@ w)
    {
        Input::rumbleTriggers(0.8f, 0.8f, 0.4f);
        machinePut("triggers", App::platform == "Windows UWP" || App::platform == "Xbox" ? "Sent to the triggers" : "Only on UWP and the Xbox One");
    }

    void awake(Widget@ w)
    {
        System::keepAwake = !System::keepAwake;
        machinePut("awake", System::keepAwake ? "On: the screen won't sleep" : "Off");
    }

    // What can change: the pads.
    void read()
    {
        array<string>@ args = System::arguments;
        string text = "";
        for (uint i = 0; i < args.length(); i++)
            text += (i > 0 ? " " : "") + args[i];
        machinePut("given", args.length() == 0 ? "Nothing followed -- (try nexgen -- level3)" : text);
        for (uint p = 0; p < 4; p++)
        {
            int b = Input::padBattery(p);
            machinePut("battery" + p, b < 0 ? "-" : b + "%");
            machinePut("battery" + p + "Meter", b < 0 ? 0.0f : float(b) / 100.0f);
        }
    }

    float refresh = 0;

    void update(float dt)
    {
        refresh += dt;
        if (refresh > 2)
        {
            refresh = 0;
            read();
        }
    }

    void draw(Canvas@ c) { machineBackground(c); }
}
