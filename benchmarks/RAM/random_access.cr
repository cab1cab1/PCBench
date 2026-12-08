require "json"

ELEMENTS = 16 * 1024 * 1024
ITERATIONS = 50_000_000

memory = Array(UInt64).new(ELEMENTS) { |i| i.to_u64 }

random = Random.new(12345)

indices = Array(Int32).new(1_000_000) do
  random.rand(ELEMENTS).to_i32
end

checksum = 0_u64

# Warm-up
indices.each do |index|
  checksum ^= memory[index]
end

start = Time.monotonic

ITERATIONS.times do |i|
  index = indices[i % indices.size]
  memory[index] &+= 1
  checksum ^= memory[index]
end

elapsed = Time.monotonic - start

operations_per_second = ITERATIONS / elapsed.total_seconds

result = {
  benchmark: "RAM Random Access",
  language: "Crystal",
  elements: ELEMENTS,
  iterations: ITERATIONS,
  elapsed_seconds: elapsed.total_seconds,
  operations_per_second: operations_per_second,
  checksum: checksum,
  success: true
}

puts result.to_json