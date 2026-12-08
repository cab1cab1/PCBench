import Foundation

let iterations: UInt64 = 50_000_000

var value: UInt64 = 0

let start = DispatchTime.now().uptimeNanoseconds

for i in 0..<iterations {
    value = value &+ i
    value = value &* 31 &+ 7
}

let end = DispatchTime.now().uptimeNanoseconds

let elapsedNs = end - start
let seconds = Double(elapsedNs) / 1_000_000_000.0

let score = seconds > 0
    ? Double(iterations) / seconds
    : 0.0

let durationMs = elapsedNs / 1_000_000

let result: [String: Any] = [
    "benchmark": "Swift Integer Workload",
    "category": "CPU",
    "language": "Swift",
    "score": score,
    "unit": "iterations/sec",
    "duration_ms": durationMs,
    "checksum": value,
    "success": true
]

let json = try JSONSerialization.data(
    withJSONObject: result,
    options: [.fragmentsAllowed, .sortedKeys]
)

print(String(data: json, encoding: .utf8)!)