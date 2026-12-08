import std.stdio;
import std.json;
import std.datetime.stopwatch;

enum size_t SIZE = 256 * 1024 * 1024;
enum int ITERATIONS = 10;

void main() {
    auto source = new ubyte[SIZE];
    auto destination = new ubyte[SIZE];

    foreach (i, ref value; source) {
        value = cast(ubyte)(i % 256);
    }

    ulong checksum = 0;

    auto sw = StopWatch(AutoStart.yes);

    foreach (run; 0 .. ITERATIONS) {
        destination[] = source[];

        checksum += destination[run % SIZE];
    }

    auto elapsed = sw.peek.total!"nsecs" / 1e9;

    double totalGB = cast(double) SIZE * ITERATIONS / 1e9;
    double bandwidth = totalGB / elapsed;

    JSONValue result = JSONValue([
        "benchmark": JSONValue("RAM Memory Copy"),
        "language": JSONValue("D"),
        "buffer_size_bytes": JSONValue(SIZE),
        "iterations": JSONValue(ITERATIONS),
        "elapsed_seconds": JSONValue(elapsed),
        "copy_gbps": JSONValue(bandwidth),
        "checksum": JSONValue(checksum),
        "success": JSONValue(true)
    ]);

    writeln(result.toPrettyString());
}