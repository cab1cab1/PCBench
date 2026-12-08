import std.stdio;
import std.json;
import std.datetime.stopwatch;

enum size_t SIZE = 256 * 1024 * 1024; // 256 MiB
enum int ITERATIONS = 10;

void main()
{
    ubyte[] destination = new ubyte[SIZE];

    auto sw = StopWatch();
    sw.start();

    foreach (run; 0 .. ITERATIONS)
    {
        ubyte value = cast(ubyte)((run + 1) & 0xFF);
        destination[] = value;
    }

    sw.stop();

    double elapsed =
        cast(double) sw.peek.total!"nsecs" / 1_000_000_000.0;

    // Verify the buffer after timing.
    ulong checksum = 0;
    foreach (value; destination)
    {
        checksum += value;
    }

    double bytesWritten = cast(double) SIZE * ITERATIONS;
    double throughput = bytesWritten / elapsed / 1_000_000_000.0;

    auto result = JSONValue([
        "benchmark": JSONValue("ram_memory_fill"),
        "language": JSONValue("D"),
        "buffer_size_bytes": JSONValue(cast(long) SIZE),
        "iterations": JSONValue(ITERATIONS),
        "elapsed_seconds": JSONValue(elapsed),
        "write_gbps": JSONValue(throughput),
        "checksum": JSONValue(cast(long) checksum)
    ]);

    writeln(result.toPrettyString());
}