use crate::protocol::BenchmarkResult;

pub trait Benchmark {
    fn name(&self) -> &str;

    fn category(&self) -> &str;

    fn language(&self) -> &str;

    fn run(&self) -> Result<BenchmarkResult, String>;
}