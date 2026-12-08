require "json"

ELEMENTS = 16 * 1024 * 1024
ITERATIONS = 100_000_000

nodes = Array(Int32).new(ELEMENTS) { |i| i }

# Shuffle the access order.
nodes.shuffle!

# Build a pointer-chasing cycle.
links = Array(Int32).new(ELEMENTS, 0)

ELEMENTS.times do |i|
  links[nodes[i]] = nodes[(i + 1) % ELEMENTS]
end

index = nodes[0]

# Warm-up
1_000_000.times do
  index = links[index]
end

start = Time.monotonic

ITERATIONS.times do
  index = links[index]
end

elapsed = Time.monotonic - start

latency_ns = elapsed.total_nanoseconds.to_f / ITERATIONS

result = {
  benchmark: "RAM Memory Latency",
  language: "Crystal",
  elements: ELEMENTS,
  iterations: ITERATIONS,
  elapsed_seconds: elapsed.total_seconds,
  latency_ns: latency_ns,
  final_index: index,
  success: true
}

puts result.to_json