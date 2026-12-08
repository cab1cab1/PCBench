require "json"

BUFFER_SIZE = 256 * 1024 * 1024 # 256 MiB
ITERATIONS = 20

buffer = Bytes.new(BUFFER_SIZE, 0_u8)

start_time = Time.monotonic

checksums = [] of UInt64
errors = 0

ITERATIONS.times do |iteration|
  value = (iteration % 256).to_u8

  buffer.fill(value)

  checksum = 0_u64

  buffer.each do |byte|
    checksum += byte.to_u64
  end

  expected = BUFFER_SIZE.to_u64 * value.to_u64

  if checksum != expected
    errors += 1
  end

  checksums << checksum
end

elapsed = Time.monotonic - start_time

puts({
  benchmark: "ram_stability",
  language: "Crystal",
  buffer_size_bytes: BUFFER_SIZE,
  iterations: ITERATIONS,
  elapsed_seconds: elapsed.total_seconds,
  errors: errors,
  checksums: checksums,
  passed: errors == 0
}.to_json)