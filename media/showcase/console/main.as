// What the original Xbox is and how its dashboard has it set up, only read: engine:settings.as decodes the raw calls.
// Nothing here writes a setting, changes the picture or touches the network.

#include "engine:settings.as"

class ConsoleScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ small = Assets::font("engine:freesans.sfn", 17);
    array<string> left, right;
    float refresh = 0;

    void onEnter() { read(); }

    string yes(bool v) { return v ? "yes" : "no"; }
    string twoDigits(int v) { return (v < 10 ? "0" : "") + v; }

    void read()
    {
        left.resize(0);
        right.resize(0);
        if (!Xbox::available)
        {
            left.insertLast("Not an original Xbox: there is nothing to read here.");
            return;
        }
        XboxClocks@ clocks = xboxClocks();
        left.insertLast("Revision " + xboxRevision() + ", video by " + xboxEncoder() + ", kernel " + Xbox::text(XboxKernel));
        left.insertLast("Processor " + formatFloat(clocks.cpu, "", 0, 0) + " MHz, front bus " + formatFloat(clocks.fsb, "", 0, 0) + " MHz, graphics " + formatFloat(clocks.gpu, "", 0, 0) +
                        " MHz, " + Xbox::memoryMegabytes + " MB");
        left.insertLast("Serial " + Xbox::text(XboxSerial) + ", sold for " + Xbox::text(XboxRegion) + ", " + Xbox::text(XboxVideo) + " on " + Xbox::text(XboxCable));
        XboxRefurb@ refurb = xboxRefurb();
        if (refurb !is null)
            left.insertLast("Turned on " + refurb.powerOns + " times");
        array<int>@ now = Xbox::universalTime();
        left.insertLast("Clock " + now[0] + "-" + twoDigits(now[1]) + "-" + twoDigits(now[2]) + " " + twoDigits(now[3]) + ":" + twoDigits(now[4]) + " universal" +
                        (Xbox::powerDownIn >= 0 ? ", off in " + Xbox::powerDownIn + " minutes" : ""));
        array<string> kinds = { "by another title", "", "from the dashboard", "from a debugger", "from an update" };
        uint kind = Xbox::launchKind;
        left.insertLast("Started " + (kind < kinds.length() && kind != 1 ? kinds[kind] : "with nothing given to it"));

        XboxSettings@ s = xboxSettings();
        right.insertLast("Language " + xboxLanguageName(s.language) + ", DVD region " + s.dvdRegion);
        right.insertLast("Video: widescreen " + yes(s.widescreen) + ", 480p " + yes(s.hd480p) + ", 720p " + yes(s.hd720p) + ", 1080i " + yes(s.hd1080i));
        array<string> audio = { "stereo", "mono", "surround" };
        right.insertLast("Audio " + (s.audio < 3 ? audio[s.audio] : "?") + ", Dolby Digital " + yes(s.ac3) + ", DTS " + yes(s.dts));
        right.insertLast("Time zone " + (-s.timeZoneMinutes / 60) + " h (" + s.standardName + "/" + s.daylightName + "), auto off " + yes(s.autoOff));
        array<XboxVideoMode@>@ modes = xboxVideoModes();
        string allowed = "Modes allowed:";
        for (uint i = 0; i < modes.length(); i++)
            allowed += " " + modes[i].name;
        right.insertLast(allowed);
        XboxNetwork@ saved = xboxNetwork();
        XboxNetwork@ current = xboxNetworkNow();
        uint link = Xbox::link;
        right.insertLast("Network " + ((link & 1) != 0 ? ((link & 4) != 0 ? "100" : "10") + " Mbit" : "unplugged") + ", " + (saved.fixedAddress ? "fixed " + saved.address : "DHCP") +
                         (current.address == "0.0.0.0" ? ", not started by this title" : ", now " + current.address));
        string pads = "Pads:";
        for (uint p = 0; p < 4; p++)
        {
            int k = Xbox::padKind(p);
            if (k >= 0)
                pads += " " + (p + 1) + " " + (k == 1 || k == 2 ? "controller" : k == 0x10 ? "wheel" : k == 0x20 || k == 0x21 ? "arcade stick" : k == 0x30 ? "flight stick" :
                                                k == 0x50 ? "light gun" : k == 0x80 ? "dance pad" : "kind " + k);
        }
        right.insertLast(pads == "Pads:" ? "No pads" : pads);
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

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        c.rect(0, 0, c.width, 720, Color(0.06f, 0.07f, 0.1f));
        c.text(font, "This console", 40, 36);
        for (uint i = 0; i < left.length(); i++)
            c.text(small, left[i], 40, 90 + float(i) * 30);
        c.text(font, "As the dashboard has it", 40, 300);
        for (uint i = 0; i < right.length(); i++)
            c.text(small, right[i], 40, 354 + float(i) * 30);
        c.text(small, "Only read: nothing here changes a setting, the picture or the network.", 40, 676, Color(0.6f, 0.65f, 0.75f));
    }
}
