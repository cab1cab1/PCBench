import std.stdio;
import std.json;
import std.file;
import std.string;
import std.datetime.stopwatch;
import std.conv;

enum size_t BUFFER_SIZE = 64 * 1024 * 1024; // 64 MiB
enum int ITERATIONS = 5;

void main()
{
    string numaPath = "/sys/devices/system/node/";

    auto nodes = JSONValue.emptyArray;

    if (!exists(numaPath))
    {
        writeln(JSONValue([
            "benchmark": JSONValue("ram_numa"),
            "language": JSONValue("D"),
            "supported": JSONValue(false),
            "reason": JSONValue("NUMA sysfs information unavailable")
        ]).toPrettyString());
        return;
    }

    foreach (entry; dirEntries(numaPath, SpanMode.shallow))
    {
        string name = entry.name;

        if (!name.startsWith("node"))
            continue;

        string nodeId = name["node".length .. $];

        try
        {
            int id = to!int(nodeId);
            string memInfoPath = name ~ "/meminfo";

            string memInfo = exists(memInfoPath)
                ? readText(memInfoPath)
                : "";

            nodes ~= JSONValue([
                "node_id": JSONValue(id),
                "meminfo_available": JSONValue(memInfo.length > 0)
            ]);
        }
        catch (Exception)
        {
            continue;
        }
    }

    auto buffer = new ubyte[BUFFER_SIZE];

    auto sw = StopWatch();
    sw.start();

    ulong checksum = 0;

    foreach (iteration; 0 .. ITERATIONS)
    {
        foreach (i; 0 .. buffer.length)
        {
            buffer[i] = cast(ubyte)((i + iteration) & 0xFF);
        }

        foreach (value; buffer)
        {
            checksum += value;
        }
    }

    sw.stop();

    double elapsed =
        cast(double) sw.peek.total!"nsecs" / 1_000_000_000.0;

    double throughput =
        cast(double) BUFFER_SIZE * ITERATIONS /
        elapsed / 1_000_000_000.0;

    auto output = JSONValue([
        "benchmark": JSONValue("ram_numa"),
        "language": JSONValue("D"),
        "supported": JSONValue(true),
        "nodes": nodes,
        "buffer_size_bytes": JSONValue(cast(long) BUFFER_SIZE),
        "iterations": JSONValue(ITERATIONS),
        "elapsed_seconds": JSONValue(elapsed),
        "write_gbps": JSONValue(throughput),
        "checksum": JSONValue(cast(long) checksum)
    ]);

    writeln(output.toPrettyString());
}