import std.stdio;
import std.datetime.stopwatch;
import std.json;
import core.memory;

enum size_t SIZE = 256 * 1024 * 1024;
enum int ITERATIONS = 10;

double benchmarkRead(ulong[] source) {
    ulong checksum = 0;

    auto sw = StopWatch(AutoStart.yes);

    foreach (i; 0 .. ITERATIONS) {
        foreach (value; source) {
            checksum += value;
        }
    }

    auto elapsed = sw.peek.total!"nsecs" / 1e9;

    return (cast(double) SIZE * ITERATIONS / 1e9) / elapsed;
}

double benchmarkWrite(ulong[] destination) {
    auto sw = StopWatch(AutoStart.yes);

    foreach (i; 0 .. ITERATIONS) {
        foreach (j; 0 .. destination.length) {
            destination[j] = cast(ulong)i;
        }
    }

    auto elapsed = sw.peek.total!"nsecs" / 1e9;

    return (cast(double) SIZE * ITERATIONS / 1e9) / elapsed;
}

double benchmarkCopy(ulong[] source, ulong[] destination) {
    auto sw = StopWatch(AutoStart.yes);

    foreach (i; 0 .. ITERATIONS) {
        destination[] = source[];
    }

    auto elapsed = sw.peek.total!"nsecs" / 1e9;

    return (cast(double) SIZE * ITERATIONS / 1e9) / elapsed;
}

void main() {
    auto source = new ulong[SIZE / ulong.sizeof];
    auto destination = new ulong[SIZE / ulong.sizeof];

    foreach (i, ref value; source) {
        value = cast(ulong)i;
    }

    auto readSpeed = benchmarkRead(source);
    auto writeSpeed = benchmarkWrite(destination);
    auto copySpeed = benchmarkCopy(source, destination);

    JSONValue result = JSONValue([
        "benchmark": JSONValue("RAM Bandwidth"),
        "language": JSONValue("D"),
        "read_gbps": JSONValue(readSpeed),
        "write_gbps": JSONValue(writeSpeed),
        "copy_gbps": JSONValue(copySpeed),
        "success": JSONValue(true)
    ]);

    writeln(result.toPrettyString());
}