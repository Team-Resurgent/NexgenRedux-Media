// The Xbox 360 as the system has it: who is signed in, their avatars (or pictures), what pads are in, its drives, the
// guide, LZX, a profile setting, the Kinect and chat voice. Two cards open the system's own keyboard and message box.
// Nothing is written. What can change is read again every second.

#include "shared:machine.as"

class Xbox360Screen : Screen
{
    array<Texture@> pictures(4);
    int waiting = 0;   // 1 the keyboard, 2 the message
    float refresh = 0;
    bool kinect = false;
    bool voice = false;
    uint heard = 0;   // bytes of player 1's voice sent back to this console, as another's would come

    void onEnter()
    {
        if (Xbox360::available)
            Xbox360::mount("hdd", "\\Device\\Harddisk0\\Partition1");
        Widget@ body = machinePage("Xbox 360", "This Xbox 360: its players, pads, drives and the system's own boxes");
        if (!Xbox360::available)
        {
            machineLine(machineCard(machineSection(body, "Not an Xbox 360"), "Nothing to read", Gray), "", "This screen reads an Xbox 360's own system");
            machineFooter("");
            return;
        }

        Widget@ grid = machineSection(body, "Try the system's own", White, 340);
        machineAction(grid, "Keyboard", "Its own keyboard, for a name", Blue, WidgetEvent(this.keyboard), "typed");
        machineAction(grid, "Message box", "Its own question, with three answers", Orange, WidgetEvent(this.message), "chose");

        @grid = machineSection(body, "Players", Green, 260);
        for (uint p = 0; p < 4; p++)
        {
            Widget@ card = machineCard(grid, "Player " + (p + 1), Green);
            Widget@ row = card.row(12);
            Widget@ face = row.custom(WidgetDraw(this.face));
            face.width = 48;
            face.height = 48;
            face.tag = int(p);
            Widget@ text = row.column(2);
            text.grow = 1;
            machineLine(text, "who" + p);
            machineLine(text, "pad" + p, "", "label");
        }

        @grid = machineSection(body, "System", Blue);
        Widget@ card = machineCard(grid, "Console", Blue);
        machineFact(card, "Kernel", "", "" + Xbox360::text(Xbox360::Text::Kernel));
        machineFact(card, "Region", "", "" + Xbox360::text(Xbox360::Text::Region));
        machineFact(card, "Video", "", "" + Xbox360::text(Xbox360::Text::Video));
        machineFact(card, "Cable", "", "" + Xbox360::text(Xbox360::Text::Cable));
        machineFact(card, "Graphics", "", "" + Xbox360::text(Xbox360::Text::Graphics));
        @card = machineCard(grid, "Heat", Red);
        machineMeterFact(card, "Processor", "cpu");
        machineMeterFact(card, "Graphics", "gpu");
        @card = machineCard(grid, "Hard disk", Purple);
        machineMeterFact(card, "Used", "hdd");
        machineFact(card, "Free", "hddFree");
        machineFact(card, "At its top", "hddFolders");
        @card = machineCard(grid, "Now", Yellow);
        machineFact(card, "Guide", "guide");
        machineFact(card, "Their music", "music");
        machineFact(card, "Storage", "storage");

        @grid = machineSection(body, "Extras", Purple);
        @card = machineCard(grid, "LZX", Purple);
        string text = "";
        for (uint i = 0; i < 40; i++)
            text += "Nexgen on the Xbox 360, squeezed as its packages are. ";
        string squeezed = Xbox360::compress(text);
        bool back = Xbox360::decompress(squeezed, text.length()) == text;
        machineFact(card, "Squeezed", "", text.length() + " bytes to " + squeezed.length());
        machineFact(card, "Back", "", back ? "the same" : "not the same");
        @card = machineCard(grid, "Profile", Purple);
        uint kind;
        string invert = Xbox360::profileSetting(0, 0x10040002, kind);   // XPROFILE_GAMER_YAXIS_INVERSION
        machineFact(card, "Y axis", "", invert.length() == 4 ? (invert[0] != 0 ? "inverted" : "as it is") : "no profile");
        @card = machineCard(grid, "Kinect", Purple);
        machineFact(card, "Bodies", "kinect");
        @card = machineCard(grid, "Voice", Purple);
        machineFact(card, "Headset", "headset");
        machineFact(card, "Talking", "talking");
        machineFact(card, "Heard back", "heard");

        machineFooter("A  press     Hold Back  menu");
        body.focus();
        read();
    }

    void face(Canvas@ c, Widget@ w)
    {
        // Their avatar's head, by the system's own renderer, drawn over the frame where it is; else their picture.
        float k = float(Window::height) / 720.0f;
        if (Xbox360::showAvatar(uint(w.tag), w.place.x * k, w.place.y * k, 48 * k, 48 * k, 1))
            return;
        Texture@ t = pictures[uint(w.tag)];
        if (t !is null)
            c.image(t, w.place.x, w.place.y, 48, 48);
        else
            c.roundRect(w.place.x, w.place.y, 48, 48, 8, Color(1, 1, 1, 0.06f));
    }

    void keyboard(Widget@ w)
    {
        if (waiting == 0 && Xbox360::askText("Your name", "As it will be shown", "Nexgen", 24))
            waiting = 1;
    }

    void message(Widget@ w)
    {
        array<string> buttons = { "Yes", "No", "Maybe" };
        if (waiting == 0 && Xbox360::askChoice("A question", "Is this the system's own message box?", buttons))
            waiting = 2;
    }

    void read()
    {
        if (!Xbox360::available)
            return;
        array<string> kinds = { "", "Controller", "Wheel", "Arcade stick", "Flight stick", "Dance pad", "Guitar", "", "Drums" };
        for (uint p = 0; p < 4; p++)
        {
            bool here = Xbox360::signedIn(p);
            machinePut("who" + p, here ? Xbox360::playerName(p) : "Not signed in");
            int kind = Xbox360::padKind(p);
            string pad = kind < 0 ? "No pad" : uint(kind) < kinds.length() && kinds[kind] != "" ? kinds[kind] : "Pad kind " + kind;
            if (kind >= 0)
                pad += (Xbox360::padFlags(p) & 0x2) != 0 ? ", wireless" : ", wired";
            machinePut("pad" + p, pad);
            if (pictures[p] is null && here)
            {
                Pixels@ face = Xbox360::playerPicture(p);
                if (face !is null)
                    @pictures[p] = face.texture;
            }
        }
        machinePut("cpu", Xbox360::cpuTemperature + " C");
        machinePut("cpuMeter", clamp(float(Xbox360::cpuTemperature) / 100.0f, 0.0f, 1.0f));
        machinePut("gpu", Xbox360::gpuTemperature + " C");
        machinePut("gpuMeter", clamp(float(Xbox360::gpuTemperature) / 100.0f, 0.0f, 1.0f));
        uint size = Xbox360::driveSize("hdd");
        uint free = size > 0 ? Xbox360::driveFree("hdd") : 0;
        machinePut("hddFree", size > 0 ? free + " of " + size + " MB" : "no hard disk");
        machinePut("hdd", size > 0 ? int(100.0f * float(size - free) / float(size)) + "%" : "");
        machinePut("hddMeter", size > 0 ? float(size - free) / float(size) : 0.0f);
        machinePut("hddFolders", size > 0 ? Xbox360::folders("hdd:\\").length() + " folders" : "");
        machinePut("guide", Xbox360::guideOpen ? "open" : "closed");
        machinePut("music", Xbox360::playerMusic ? "playing" : "not playing");
        machinePut("storage", "changed " + Xbox360::storageChanges + " times");
        if (!kinect)
            kinect = Xbox360::startKinect();
        uint bodies = kinect ? Xbox360::readKinect() : 0;
        machinePut("kinect", !kinect ? "no Kinect" : bodies == 0 ? "nobody in view" : "following " + bodies);
        if (!voice)
            voice = Xbox360::startVoice();
        machinePut("headset", !voice ? "no voice" : Xbox360::headset(0) ? "player 1 has one" : "none in");
        machinePut("talking", Xbox360::talking(0) ? "player 1" : "nobody");
        machinePut("heard", heard + " bytes");
    }

    void update(float dt)
    {
        // What player 1 says comes back to this console as another's would, heard through the headset: a game sends
        // voiceData over the network instead, with Xbox360::xuid, and the other console calls hearVoice.
        if (voice)
        {
            string said = Xbox360::voiceData(0);
            if (said.length() > 0 && Xbox360::hearVoice(Xbox360::xuid(0) ^ 1, said))
                heard += said.length();
        }
        refresh += dt;
        if (refresh > 1)
        {
            refresh = 0;
            read();
        }
        if (waiting != 0 && Xbox360::asked != 0)
        {
            if (waiting == 1)
                machinePut("typed", Xbox360::asked == 2 ? "Cancelled" : "Typed: " + Xbox360::answer);
            else
                machinePut("chose", Xbox360::asked == 2 ? "Cancelled" : "Chose " + (Xbox360::choice == 0 ? "Yes" : Xbox360::choice == 1 ? "No" : "Maybe"));
            waiting = 0;
        }
    }

    void draw(Canvas@ c) { machineBackground(c); }
}
