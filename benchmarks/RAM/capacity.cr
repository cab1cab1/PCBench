require "json"

CHUNK_SIZE = 64 * 1024 * 1024 # 64 MiB
MAX_CHUNKS = 64                # Maximum test allocation: 4 GiB

chunks = [] of Bytes
allocated_bytes = 0_u64
checksum = 0_u64
error_message = nil

start_time = Time.monotonic

MAX_CHUNKS.times do
  begin
    chunk = Bytes.new(CHUNK_SIZE, 0_u8)

    # Touch each page so the allocation is actually accessed.
    page_size = 4096
    offset = 0

    while offset < chunk.size
      chunk[offset] = 1_u8
      offset += page_size
    end

    checksum += chunk[0]
    chunks << chunk
    allocated_bytes += CHUNK_SIZE
  rescue ex
    error_message = ex.message
    break
  end
end

elapsed = Time.monotonic - start_time

puts({
  benchmark: "ram_capacity",
  language: "Crystal",
  chunk_size_bytes: CHUNK_SIZE,
  allocated_bytes: allocated_bytes,
  allocated_gib: allocated_bytes.to_f / (1024.0 ** 3),
  elapsed_seconds: elapsed.total_seconds,
  checksum: checksum,
  error: error_message
}.to_json)