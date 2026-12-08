import std.stdio;
import std.file;
import std.datetime.stopwatch;
import std.random;
import std.parallelism;
import std.conv;
import std.format;

enum BLOCK_SIZE = 4096;
enum FILE_SIZE = 256 * 1024 * 1024;
enum OPERATIONS = 20000;

struct Result {
    size_t queueDepth;
    double elapsed;
    double iops;
}

void runTest(size_t queueDepth, string filename) {
    auto file = File(filename, "rb+");
    auto offsets = new ulong[](OPERATIONS);

    auto rng = Random(12345);

    foreach (i; 0 .. OPERATIONS) {
        offsets[i] = uniform(
            0UL,
            cast(ulong)(FILE_SIZE / BLOCK_SIZE),
            rng
        ) * BLOCK_SIZE;
    }

    auto watch = StopWatch(AutoStart.yes);

    // Process batches of independent random reads.
    foreach (batchStart; iota(0, OPERATIONS, queueDepth)) {
        auto batchEnd = batchStart + queueDepth;

        if (batchEnd > OPERATIONS)
            batchEnd = OPERATIONS;

        auto pool = taskPool(queueDepth);

        foreach (i; batchStart .. batchEnd) {
            pool.put(task({
                auto worker = File(filename, "rb");
                ubyte[BLOCK_SIZE] buffer;

                worker.seek(cast(long)offsets[i]);
                worker.rawRead(buffer[]);
                worker.close();
            }));
        }

        pool.finish();
    }

    watch.stop();

    double seconds = watch.peek.total!"usecs" / 1_000_000.0;
    double iops = seconds > 0 ? OPERATIONS / seconds : 0;

    writeln("Queue depth: ", queueDepth);
    writefln("Elapsed: %.4f seconds", seconds);
    writefln("IOPS: %.2f", iops);
    writeln();
}

void main() {
    string filename = "pcbench_nvme_queue.tmp";

    writeln("PCBench NVMe Queue Scaling");
    writeln("--------------------------");

    if (exists(filename)) {
        writeln("ERROR: Test file already exists.");
        return;
    }

    // Initialize a temporary test file.
    auto file = File(filename, "wb");

    ubyte[BLOCK_SIZE] buffer;
    buffer[] = 0x5A;

    foreach (i; 0 .. FILE_SIZE / BLOCK_SIZE) {
        file.rawWrite(buffer[]);
    }

    file.close();

    foreach (depth; [1, 2, 4, 8, 16, 32]) {
        runTest(depth, filename);
    }

    remove(filename);
}
