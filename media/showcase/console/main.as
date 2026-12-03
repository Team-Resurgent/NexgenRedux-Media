// What the original Xbox is and how its dashboard has it set up, only read: engine:settings.as decodes the raw calls.
// Nothing here writes a setting, changes the picture or touches the network. What can change (the clock, the network
// and the pads) is read again every two seconds.

#include "engine:settings.as"
#include "shared:machine.as"

class ConsoleScreen : Screen
{
    float refresh = 0;

    string twoDigits(int v) { return (v < 10 ? "0" : "") + v; }

    void onEnter()
    {
        Widget@ body = machinePage("Console", "This original Xbox, and how its dashboard has it set up");
        if (!Xbox::available)
        {
            machineLine(machineCard(machineSection(body, "Not an original Xbox"), "Nothing to read", Gray), "", "This screen reads an original Xbox's own hardware");
            machineFooter("");
            return;
        }

        Widget@ grid = machineSection(body, "Hardware", Blue);
        XboxClocks@ clocks = xboxClocks();
        Widget@ card = machineCard(grid, "Processor", Blue);
        machineFact(card, "Processor", "", formatFloat(clocks.cpu, "", 0, 0) + " MHz");
        machineFact(card, "Front bus", "", formatFloat(clocks.fsb, "", 0, 0) + " MHz");
        machineFact(card, "Graphics", "", formatFloat(clocks.gpu, "", 0, 0) + " MHz");
        machineFact(card, "Memory", "", Xbox::memoryMegabytes + " MB");
        @card = machineCard(grid, "Board", Blue);
        machineFact(card, "Revision", "", xboxRevision());
        machineFact(card, "Video by", "", xboxEncoder());
        machineFact(card, "Kernel", "", Xbox::text(Xbox::Text::Kernel));
        @card = machineCard(grid, "Identity", Blue);
        machineFact(card, "Serial", "", Xbox::text(Xbox::Text::Serial));
        machineFact(card, "Sold for", "", Xbox::text(Xbox::Text::Region));
        machineFact(card, "Video", "", Xbox::text(Xbox::Text::Video) + " on " + Xbox::text(Xbox::Text::Cable));
        @card = machineCard(grid, "Running", Blue);
        XboxRefurb@ refurb = xboxRefurb();
        machineFact(card, "Turned on", "", refurb !is null ? refurb.powerOns + " times" : "unknown");
        array<string> kinds = { "by another title", "", "from the dashboard", "from a debugger", "from an update" };
        uint kind = Xbox::launchKind;
        machineFact(card, "Started", "", kind < kinds.length() && kind != 1 ? kinds[kind] : "with nothing given to it");
        machineFact(card, "Clock", "clock");
        machineFact(card, "Turns off", "off");

        @grid = machineSection(body, "As the dashboard has it", Purple);
        XboxSettings@ s = xboxSettings();
        @card = machineCard(grid, "Language and time", Purple);
        machineFact(card, "Language", "", xboxLanguageName(s.language));
        machineFact(card, "DVD region", "", "" + s.dvdRegion);
        machineFact(card, "Time zone", "", (-s.timeZoneMinutes / 60) + " h, " + s.standardName + "/" + s.daylightName);
        machineFact(card, "Auto off", "", machineYes(s.autoOff));
        @card = machineCard(grid, "Video", Purple);
        machineFact(card, "Widescreen", "", machineYes(s.widescreen));
        machineFact(card, "HD", "", "480p " + machineYes(s.hd480p) + ", 720p " + machineYes(s.hd720p) + ", 1080i " + machineYes(s.hd1080i));
        array<XboxVideoMode@>@ modes = xboxVideoModes();
        string allowed = "";
        for (uint i = 0; i < modes.length(); i++)
            allowed += (i > 0 ? ", " : "") + modes[i].name;
        machineFact(card, "Modes", "", allowed);
        @card = machineCard(grid, "Audio", Purple);
        array<string> audio = { "stereo", "mono", "surround" };
        machineFact(card, "Output", "", s.audio < 3 ? audio[s.audio] : "?");
        machineFact(card, "Dolby Digital", "", machineYes(s.ac3));
        machineFact(card, "DTS", "", machineYes(s.dts));
        @card = machineCard(grid, "Network", Purple);
        XboxNetwork@ saved = xboxNetwork();
        machineFact(card, "Address", "", saved.fixedAddress ? "fixed, " + saved.address : "DHCP");
        machineFact(card, "Link", "link");
        machineFact(card, "Now", "now");

        @grid = machineSection(body, "Pads", Green, 200);
        for (uint p = 0; p < 4; p++)
            machineLine(machineCard(grid, "Port " + (p + 1), Green), "pad" + p);

        machineFooter("Only read: nothing here changes a setting, the picture or the network.");
        body.focus();
        read();
    }

    // What can change while the screen is open.
    void read()
    {
        if (!Xbox::available)
            return;
        array<int>@ now = Xbox::universalTime();
        machinePut("clock", now[0] + "-" + twoDigits(now[1]) + "-" + twoDigits(now[2]) + " " + twoDigits(now[3]) + ":" + twoDigits(now[4]) + " universal");
        machinePut("off", Xbox::powerDownIn >= 0 ? "in " + Xbox::powerDownIn + " minutes" : "never");
        uint link = Xbox::link;
        machinePut("link", (link & 1) != 0 ? ((link & 4) != 0 ? "100" : "10") + " Mbit" : "unplugged");
        XboxNetwork@ current = xboxNetworkNow();
        machinePut("now", current.address == "0.0.0.0" ? "not started by this title" : current.address);
        for (uint p = 0; p < 4; p++)
        {
            int k = Xbox::padKind(p);
            machinePut("pad" + p, k < 0 ? "Nothing in" : k == 1 || k == 2 ? "Controller" : k == 0x10 ? "Wheel" : k == 0x20 || k == 0x21 ? "Arcade stick" : k == 0x30 ? "Flight stick" :
                                       k == 0x50 ? "Light gun" : k == 0x80 ? "Dance pad" : "Kind " + k);
        }
    }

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
