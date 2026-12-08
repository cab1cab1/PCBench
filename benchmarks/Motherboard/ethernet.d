
import std.stdio;
import std.json;
import std.file;
import std.string;
import std.conv;
import std.algorithm;
import std.array;

enum string NET_PATH = "/sys/class/net/";

string readSafe(string path)
{
    try
    {
        if (!exists(path))
            return "Unknown";

        return readText(path).strip();
    }
    catch (Exception)
    {
        return "Unknown";
    }
}

string normalizeSpeed(string speed)
{
    if (speed == "-1" || speed.length == 0)
        return "Unknown";

    try
    {
        if (to!long(speed) <= 0)
            return "Unknown";
    }
    catch (Exception)
    {
        return "Unknown";
    }

    return speed;
}

bool isPhysical(string base)
{
    return exists(base ~ "device");
}

void main()
{
    JSONValue interfaces = JSONValue.emptyArray;
    string[] names;

    if (exists(NET_PATH))
    {
        foreach (entry; dirEntries(NET_PATH, SpanMode.shallow))
        {
            string name = entry.name;
            string base = NET_PATH ~ name ~ "/";

            string type = readSafe(base ~ "type");

            // Linux ARPHRD_ETHER = 1.
            if (type != "1")
                continue;

            names ~= name;
        }
    }

    sort(names);

    foreach (name; names)
    {
        string base = NET_PATH ~ name ~ "/";

        string speed = normalizeSpeed(readSafe(base ~ "speed"));

        JSONValue interface = JSONValue([
            "name": JSONValue(name),
            "mac_address": JSONValue(readSafe(base ~ "address")),
            "state": JSONValue(readSafe(base ~ "operstate")),
            "speed_mbps": JSONValue(speed),
            "carrier": JSONValue(readSafe(base ~ "carrier")),
            "duplex": JSONValue(readSafe(base ~ "duplex")),
            "physical": JSONValue(isPhysical(base))
        ]);

        interfaces ~= interface;
    }

    JSONValue output = JSONValue([
        "benchmark": JSONValue("motherboard_ethernet_inventory"),
        "language": JSONValue("D"),
        "platform": JSONValue("Linux"),
        "interface_count": JSONValue(names.length),
        "interfaces": interfaces
    ]);

    writeln(output.toPrettyString());
}
