use crate::benchmark::Benchmark;
use crate::protocol::BenchmarkResult;

pub struct BenchmarkRegistry {
    benchmarks: Vec<Box<dyn Benchmark>>,
}

impl BenchmarkRegistry {
    pub fn new() -> Self {
        Self {
            benchmarks: Vec::new(),
        }
    }

    pub fn register<B: Benchmark + 'static>(&mut self, benchmark: B) {
        self.benchmarks.push(Box::new(benchmark));
    }

    pub fn list(&self) {
        println!("\nAvailable benchmarks:");

        for benchmark in &self.benchmarks {
            println!(
                "- {} [{}] ({})",
                benchmark.name(),
                benchmark.category(),
                benchmark.language()
            );
        }
    }

    pub fn run_filtered(
        &self,
        category: Option<&str>,
        language: Option<&str>,
    ) -> Vec<BenchmarkResult> {
        let mut results = Vec::new();

        for benchmark in &self.benchmarks {
            if let Some(category) = category {
                if !benchmark.category().eq_ignore_ascii_case(category) {
                    continue;
                }
            }

            if let Some(language) = language {
                if !benchmark.language().eq_ignore_ascii_case(language) {
                    continue;
                }
            }

            println!("\nRunning: {}", benchmark.name());

            let result = match benchmark.run() {
                Ok(result) => {
                    println!("Score: {:.2} {}", result.score, result.unit);
                    result
                }
                Err(error) => {
                    eprintln!("Benchmark failed: {error}");

                    BenchmarkResult::failed(
                        benchmark.name(),
                        benchmark.category(),
                        benchmark.language(),
                        error,
                    )
                }
            };

            results.push(result);
        }

        results
    }
}