import kotlin.system.measureNanoTime
import java.util.Locale

fun main() {
    val iterations = 50_000_000L

    var value = 0L

    val elapsedNs = measureNanoTime {
        for (i in 0 until iterations) {
            value += i
            value = value * 31L + 7L
        }
    }

    val seconds = elapsedNs / 1_000_000_000.0

    val score = if (seconds > 0.0) {
        iterations / seconds
    } else {
        0.0
    }

    val durationMs = elapsedNs / 1_000_000L

    val json = String.format(
        Locale.ROOT,
        """{"benchmark":"Kotlin Integer Workload","category":"CPU","language":"Kotlin","score":%.2f,"unit":"iterations/sec","duration_ms":%d,"checksum":%d,"success":true}""",
        score,
        durationMs,
        value
    )

    println(json)
}