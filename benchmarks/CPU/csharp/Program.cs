using System;
using System.Diagnostics;

const ulong iterations = 50_000_000;

var stopwatch = Stopwatch.StartNew();

ulong value = 0;

for (ulong i = 0; i < iterations; i++)
{
    value = unchecked(value + i);
    value = unchecked(value * 31 + 7);
}

stopwatch.Stop();

double seconds = stopwatch.Elapsed.TotalSeconds;

double score = seconds > 0
    ? iterations / seconds
    : 0;

Console.WriteLine(
    $$"""
    {"benchmark":"C# Integer Workload","category":"CPU","language":"C#","score":{{score}},"unit":"iterations/sec","duration_ms":{{stopwatch.ElapsedMilliseconds}},"checksum":{{value}},"success":true}
    """
);