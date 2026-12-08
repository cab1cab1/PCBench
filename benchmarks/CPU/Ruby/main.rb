#!/usr/bin/env ruby

require 'json'

ITERATIONS = 50_000_000

value = 0

start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)

ITERATIONS.times do |i|
  value = (value + i) * 31 + 7
end

end_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)

duration = end_time - start_time
score = duration.positive? ? ITERATIONS / duration : 0.0

result = {
  benchmark: 'Ruby Integer Workload',
  category: 'CPU',
  language: 'Ruby',
  score: score,
  unit: 'iterations/sec',
  duration_ms: (duration * 1000).round,
  checksum: value,
  success: true
}

puts JSON.generate(result)