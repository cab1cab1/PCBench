require "json"

ITERATIONS = 100_000
ALLOCATION_SIZE = 4096 # 4 KiB

allocations = [] of Bytes

GC.disable

start_time = Time.monotonic

ITERATIONS.times do
  allocations << Bytes.new(ALLOCATION_SIZE, 0_u8)
end

allocation_time = Time.monotonic - start_time

allocations.clear

release_start = Time.monotonic
GC.enable
GC.collect
release_time = Time.monotonic - release_start

puts({
  benchmark: "ram_allocation",
  language: "Crystal",
  iterations: ITERATIONS,
  allocation_size_bytes: ALLOCATION_SIZE,
  total_allocated_bytes: ITERATIONS * ALLOCATION_SIZE,
  allocation_seconds: allocation_time.total_seconds,
  release_seconds: release_time.total_seconds,
  score: ITERATIONS / allocation_time.total_seconds,
  unit: "allocations/sec"
}.to_json)