// The original Xbox's hard disk, only read: its model and serial as the system has them, its partitions from its
// table (or the usual ones), what FATX each says of itself, how full each drive is, and the memory units. Elsewhere,
// the same read from a picture of a disk made here in memory, so the library can be seen on any machine.
// Nothing here writes: engine:disk.as can, and only what is sure of itself should do that to a real disk.

#include "engine:disk.as"
#include "shared:machine.as"

class DisksScreen : Screen
{
    void onEnter()
    {
        Xbox::Disk@ disk = Xbox::available ? Xbox::disk(0) : null;
        bool real = disk !is null;
        if (!real)
            @disk = pictureOfADisk();
        Widget@ body = machinePage("Disks", real ? "This Xbox's hard disk, its partitions and drives, only read"
                                                 : "Not an Xbox: a picture of a disk, made here in memory");

        // The disk itself
        Widget@ grid = machineSection(body, "Hard disk", White, 420);
        Widget@ card = machineCard(grid, real ? Xbox::text(Xbox::Text::DiskModel) : "A picture of a disk", Blue);
        if (real)
            machineFact(card, "Serial", "serial", Xbox::text(Xbox::Text::DiskSerial));
        machineFact(card, "Size", "size", sizeOf(disk.sectors));
        string first = disk.read(0);
        bool table = first.substr(0, 16) == "****PARTINFO****";
        machineFact(card, "Table", "table", table ? "its own, at sector 0" : real ? "none: as the system has them" : "none: the usual ones");
        string start = "";
        for (uint i = 0; i < 8 && i < first.length(); i++)
            start += (i > 0 ? " " : "") + formatInt(first[i], "0H", 2);
        machineFact(card, "Sector 0", "sector0", start + " ...");

        // Its partitions, with how full the drive on each is
        array<XboxPartition@>@ parts = xboxPartitions(disk);
        @grid = machineSection(body, "Partitions", Blue);
        for (uint i = 0; i < parts.length(); i++)
        {
            XboxPartition@ p = parts[i];
            string letter = driveOf(p.name);
            @card = machineCard(grid, "Partition " + p.number + (letter != "" ? "   " + letter + ":" : ""), letter == "C" ? Orange : letter == "E" ? Green : letter == "F" || letter == "G" ? Purple : Gray);
            machineFact(card, "Name", "", p.name);
            machineFact(card, "Size", "", sizeOf(p.sectors));
            machineFact(card, "Starts at", "", "sector " + p.start);
            FatxInfo@ fatx = fatxInfo(disk, p);
            machineFact(card, "Clusters", "", fatx is null ? "not FATX" : "FATX, " + (fatx.clusterBytes() / 1024) + " KB");
            uint size = real && letter != "" ? Xbox::driveSize(letter) : 0;
            if (size > 0)
            {
                uint free = Xbox::driveFree(letter);
                machineMeter(card, "", float(size - free) / float(size));
                machineLine(card, "", free + " of " + size + " MB free", "label");
            }
        }

        // Memory units
        if (Xbox::available)
        {
            @grid = machineSection(body, "Memory units", Yellow);
            uint units = Xbox::memoryUnits;
            for (uint b = 0; b < 8; b++)
            {
                if ((units & (1 << b)) == 0)
                    continue;
                @card = machineCard(grid, "Port " + (b / 2 + 1) + (b % 2 == 0 ? ", top" : ", bottom"), Yellow);
                machineLine(card, "", "In");
            }
            if (units == 0)
                machineLine(machineCard(grid, "None in", Gray), "", "A memory unit put in shows here when the screen is opened");
        }
        machineFooter("Only read: nothing here writes, formats or sends a raw command.");
        body.focus();
    }

    // "XBOX DATA E" is E, "DRIVE F" is F.
    string driveOf(const string &in name)
    {
        if (name.length() >= 2 && name[name.length() - 2] == 32)
            return name.substr(name.length() - 1);
        return "";
    }

    // A small disk in memory: a table of two partitions, each with a FATX header, as a formatter leaves them.
    Xbox::Disk@ pictureOfADisk()
    {
        Xbox::Disk@ disk = Xbox::Disk(diskZeros(64 * 512));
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

    string sizeOf(uint64 sectors) { return sectors < 2048 ? "" + (sectors / 2) + " KB" : sectors < 2048 * 10240 ? "" + (sectors / 2048) + " MB" : formatFloat(double(sectors) / (2048.0 * 1024.0), "", 0, 1) + " GB"; }

    void update(float dt) {}

    void draw(Canvas@ c) { machineBackground(c); }
}
