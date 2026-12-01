// The original Xbox's hard disk, only read: its model and serial as the system has them, its partitions from its
// table (or the usual ones), what FATX each says of itself, and the drives and memory units. Elsewhere, the same
// read from a picture of a disk made here in memory, so the library can be seen on any machine.
// Nothing here writes: engine:disk.as can, with Xbox::unsafe, and only that should be trusted with a real disk.

#include "engine:disk.as"

class DisksScreen : Screen
{
    Font@ font = Assets::font("engine:freesans.sfn", 22);
    Font@ small = Assets::font("engine:freesans.sfn", 18);
    array<string> lines;
    string title;

    void onEnter()
    {
        XboxDisk@ disk = Xbox::available ? Xbox::disk(0) : null;
        if (disk !is null)
        {
            title = "This Xbox's hard disk: " + Xbox::text(XboxDiskModel) + ", " + Xbox::text(XboxDiskSerial) + ", " + (disk.sectors / 2048) + " MB";
        }
        else
        {
            @disk = pictureOfADisk();
            title = Xbox::available ? "The hard disk couldn't be opened" : "Not an Xbox: a picture of a disk, made here in memory";
        }
        array<XboxPartition@>@ parts = xboxPartitions(disk);
        bool table = disk.read(0).substr(0, 16) == "****PARTINFO****";
        string first = disk.read(0);
        string start = "Sector 0 (" + first.length() + " bytes) begins:";
        for (uint i = 0; i < 24 && i < first.length(); i++)
            start += " " + formatInt(first[i], "0H", 2);
        lines.insertLast(start);
        if (disk.isImage)
            lines.insertLast(table ? "Its own table, of " + parts.length() + " partitions:" : "The usual " + parts.length() + " partitions:");
        else
            lines.insertLast((table ? "A table on the disk; " : "No table on the disk; ") + parts.length() + " partitions, as the system has them:");
        for (uint i = 0; i < parts.length(); i++)
        {
            XboxPartition@ p = parts[i];
            FatxInfo@ fatx = fatxInfo(disk, p);
            string what = fatx is null ? "not FATX" : "FATX, clusters of " + (fatx.clusterBytes() / 1024) + " KB";
            lines.insertLast("Partition" + p.number + "   " + p.name + "   " + sizeOf(p.sectors) + " at sector " + p.start + "   " + what);
        }
        if (Xbox::available)
        {
            // Four to a line, so they fit.
            string drives = "Drives:";
            uint shown = 0;
            array<string> letters = { "C", "E", "F", "G", "X", "Y", "Z" };
            for (uint i = 0; i < letters.length(); i++)
            {
                uint size = Xbox::driveSize(letters[i]);
                if (size == 0)
                    continue;
                if (shown > 0 && shown % 4 == 0)
                {
                    lines.insertLast(drives);
                    drives = "            ";
                }
                drives += "   " + letters[i] + " " + Xbox::driveFree(letters[i]) + " of " + size + " MB free";
                shown++;
            }
            lines.insertLast(drives);
            uint units = Xbox::memoryUnits;
            string mus = "Memory units in:";
            for (uint b = 0; b < 8; b++)
            {
                if ((units & (1 << b)) != 0)
                    mus += "   port " + (b / 2 + 1) + (b % 2 == 0 ? " top" : " bottom");
            }
            lines.insertLast(units == 0 ? "No memory units in" : mus);
        }
    }

    // A small disk in memory: a table of two partitions, each with a FATX header, as a formatter leaves them.
    XboxDisk@ pictureOfADisk()
    {
        XboxDisk@ disk = XboxDisk(diskZeros(64 * 512));
        array<XboxPartition@> parts = { XboxPartition("XBOX DATA E", 1, 4, 20), XboxPartition("DRIVE F", 6, 30, 30) };
        writeXboxPartitions(disk, parts);
        array<uint> clusters = { 32, 128 };
        for (uint i = 0; i < parts.length(); i++)
        {
            string head = diskZeros(512);
            head[0] = 70; head[1] = 65; head[2] = 84; head[3] = 88;   // FATX
            head = diskPutNumber(head, 4, 4, 0x1234 + i);
            head = diskPutNumber(head, 8, 4, clusters[i]);
            head = diskPutNumber(head, 12, 4, 1);
            disk.write(parts[i].start, head);
        }
        return disk;
    }

    string sizeOf(uint64 sectors) { return sectors < 2048 ? "" + (sectors / 2) + " KB" : "" + (sectors / 2048) + " MB"; }

    void update(float dt) {}

    void draw(Canvas@ c)
    {
        c.designHeight(720);
        c.rect(0, 0, c.width, 720, Color(0.06f, 0.07f, 0.1f));
        c.text(font, title, 40, 36);
        for (uint i = 0; i < lines.length(); i++)
            c.text(small, lines[i], 40, 96 + float(i) * 34, i == 0 ? Color(0.7f, 0.8f, 1) : White);
        c.text(small, "Only read: writing, formatting and raw commands wait for Xbox::unsafe, and aren't used here.", 40, 660, Color(0.6f, 0.65f, 0.75f));
    }
}
