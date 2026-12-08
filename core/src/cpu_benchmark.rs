use std::time::Instant;

use crate::benchmark::Benchmark;
use crate::protocol::BenchmarkResult;

pub struct CpuIntegerBenchmark;

impl Benchmark for CpuIntegerBenchmark {
    fn name(&self) -> &'static str {
        "CPU Integer Workload"
    }

    fn category(&self) -> &'static str {
        "CPU"
    }

    fn language(&self) -> &'static str {
        "Rust"
    }

    fn run(&self) -> Result<BenchmarkResult, String> {
        let iterations: u64 = 50_000_000;

        let start = Instant::now();

        let mut value: u64 = 0;

        for i in 0..iterations {
            value = value
                .wrapping_add(i)
                .wrapping_mul(31)
                .wrapping_add(7);
        }

        let duration = start.elapsed();

        // Prevent the workload result from being discarded.
        std::hint::black_box(value);

        let milliseconds = duration.as_millis() as u64;

        let score = if duration.as_secs_f64() > 0.0 {
            iterations as f64 / duration.as_secs_f64()
        } else {
            0.0
        };

        Ok(BenchmarkResult::new(
            self.name(),
            self.category(),
            self.language(),
            score,
            "iterations/sec",
            milliseconds,
        ))
    }
}