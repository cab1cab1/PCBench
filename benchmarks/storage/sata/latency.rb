#!/usr/bin/env ruby

require "securerandom"
require "benchmark"
require "fileutils"

FILE_NAME = "pcbench_sata_latency.tmp"
FILE_SIZE = 64 * 1024 * 1024
BLOCK_SIZE = 4096
OPERATIONS = 10_000

def percentile(values, percentage)
  sorted = values.sort
  index = ((percentage / 100.0) * (sorted.length - 1)).ceil
  sorted[index]
end

puts "PCBench SATA Latency Benchmark"
puts "--------------------------------"

begin
  # Create and initialize a temporary test file.
  File.open(FILE_NAME, "wx+b") do |file|
    chunk = "P" * BLOCK_SIZE

    (FILE_SIZE / BLOCK_SIZE).times do
      file.write(chunk)
    end

    file.flush
    file.fsync

    offsets = Array.new(OPERATIONS) do
      rand(FILE_SIZE / BLOCK_SIZE) * BLOCK_SIZE
    end

    read_latencies = []

    offsets.each do |offset|
      elapsed = Benchmark.realtime do
        file.seek(offset)
        file.read(BLOCK_SIZE)
      end

      read_latencies << elapsed * 1000.0
    end

    write_latencies = []

    offsets.each do |offset|
      elapsed = Benchmark.realtime do
        file.seek(offset)
        file.write(chunk)
      end

      write_latencies << elapsed * 1000.0
    end

    file.flush
    file.fsync

    puts "File size: #{FILE_SIZE / 1024 / 1024} MiB"
    puts "Block size: #{BLOCK_SIZE} bytes"
    puts "Operations: #{OPERATIONS}"

    {
      "Read" => read_latencies,
      "Write" => write_latencies
    }.each do |name, results|
      puts "\n#{name} latency:"
      puts format("  Average: %.4f ms", results.sum / results.length)
      puts format("  Median:  %.4f ms", percentile(results, 50))
      puts format("  P95:     %.4f ms", percentile(results, 95))
    end
  end
ensure
  FileUtils.rm_f(FILE_NAME)
end

puts "\nTemporary file cleaned up."
