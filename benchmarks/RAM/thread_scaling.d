import std.stdio;
import std.json;
import std.parallelism;
import std.datetime.stopwatch;
import core.atomic;

enum size_t TOTAL_SIZE = 512 * 1024 * 1024; // 512 MiB
enum int MAX_THREADS = 16;

struct WorkerResult
{
    ulong checksum;
}

void main()
{
    int availableThreads = cast(int) totalCPUs;
    int threadLimit = availableThreads < MAX_THREADS
        ? availableThreads
        : MAX_THREADS;

    auto results = JSONValue.emptyArray;

    foreach (threadCount; 1 .. threadLimit + 1)
    {
        size_t chunkSize = TOTAL_SIZE / threadCount;
        auto buffers = new ubyte[][](threadCount);

        foreach (i; 0 .. threadCount)
        {
            buffers[i] = new ubyte[chunkSize];
        }

        auto sw = StopWatch();
        sw.start();

        foreach (i; 0 .. threadCount)
        {
            auto buffer = buffers[i];
            taskPool.put({
                foreach (j; 0 .. buffer.length)
                {
                    buffer[j] = cast(ubyte)((j + i) & 0xFF);
                }
            });
        }

        taskPool.finish(true);
        sw.stop();

        double elapsed =
            cast(double) sw.peek.total!"nsecs" / 1_000_000_000.0;

        ulong checksum = 0;

        foreach (buffer; buffers)
        {
            foreach (value; buffer)
            {
                checksum += value;
            }
        }

        double bytesWritten = cast(double) chunkSize * threadCount;
        double throughput = bytesWritten / elapsed / 1_000_000_000.0;

        results ~= JSONValue([
            "threads": JSONValue(threadCount),
            "elapsed_seconds": JSONValue(elapsed),
            "write_gbps": JSONValue(throughput),
            "checksum": JSONValue(cast(long) checksum)
        ]);
    }

    auto output = JSONValue([
        "benchmark": JSONValue("ram_thread_scaling"),
        "language": JSONValue("D"),
        "total_size_bytes": JSONValue(cast(long) TOTAL_SIZE),
        "results": results
    ]);

    writeln(output.toPrettyString());
}