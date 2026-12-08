import java.util.concurrent.TimeUnit;

public class Main {

    public static void main(String[] args) {
        final long iterations = 50_000_000L;

        long value = 0;

        long start = System.nanoTime();

        for (long i = 0; i < iterations; i++) {
            value += i;
            value = value * 31 + 7;
        }

        long end = System.nanoTime();

        long elapsedNs = end - start;
        double seconds = elapsedNs / 1_000_000_000.0;

        double score = seconds > 0
                ? iterations / seconds
                : 0.0;

        long durationMs =
                TimeUnit.NANOSECONDS.toMillis(elapsedNs);

        String json = String.format(
            java.util.Locale.ROOT,
            "{\"benchmark\":\"Java Integer Workload\","
            + "\"category\":\"CPU\","
            + "\"language\":\"Java\","
            + "\"score\":%.2f,"
            + "\"unit\":\"iterations/sec\","
            + "\"duration_ms\":%d,"
            + "\"checksum\":%d,"
            + "\"success\":true}",
            score,
            durationMs,
            value
        );

        System.out.println(json);
    }
}