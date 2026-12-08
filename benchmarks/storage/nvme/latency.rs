use std::fs::{File, OpenOptions};
use std::io::{Read, Seek, SeekFrom, Write};
use std::time::Instant;

const FILE_NAME: &str = "pcbench_nvme_latency.tmp";
const FILE_SIZE: u64 = 64 * 1024 * 1024;
const BLOCK_SIZE: usize = 4096;
const OPERATIONS: usize = 10_000;

fn percentile(values: &[f64], p: f64) -> f64 {
    let mut sorted = values.to_vec();
    sorted.sort_by(|a, b| a.total_cmp(b));

    let index = ((p * (sorted.len() - 1) as f64).ceil()) as usize;
    sorted[index]
}

fn report(name: &str, values: &[f64]) {
    let average = values.iter().sum::<f64>() / values.len() as f64;

    println!("\n{}:", name);
    println!("  Average: {:.4} ms", average);
    println!("  Median:  {:.4} ms", percentile(values, 0.50));
    println!("  P95:     {:.4} ms", percentile(values, 0.95));
    println!("  P99:     {:.4} ms", percentile(values, 0.99));
}

fn run() -> std::io::Result<()> {
    println!("PCBench NVMe Latency Benchmark");
    println!("------------------------------");

    let mut file = OpenOptions::new()
        .read(true)
        .write(true)
        .create_new(true)
        .open(FILE_NAME)?;

    let mut buffer = vec![b'P'; BLOCK_SIZE];

    // Initialize the test file.
    for _ in 0..(FILE_SIZE / BLOCK_SIZE as u64) {
        file.write_all(&buffer)?;
    }

    file.sync_all()?;

    let mut rng_state: u64 = 0x123456789ABCDEF0;

    let mut offsets = Vec::with_capacity(OPERATIONS);

    for _ in 0..OPERATIONS {
        // Simple deterministic pseudo-random sequence.
        rng_state ^= rng_state << 13;
        rng_state ^= rng_state >> 7;
        rng_state ^= rng_state << 17;

        let block_count = FILE_SIZE / BLOCK_SIZE as u64;
        let offset = (rng_state % block_count) * BLOCK_SIZE as u64;

        offsets.push(offset);
    }

    let mut random_read = Vec::with_capacity(OPERATIONS);
    let mut random_write = Vec::with_capacity(OPERATIONS);

    // Random read latency.
    for &offset in &offsets {
        let start = Instant::now();

        file.seek(SeekFrom::Start(offset))?;
        file.read_exact(&mut buffer)?;

        random_read.push(start.elapsed().as_secs_f64() * 1000.0);
    }

    // Random write latency.
    for &offset in &offsets {
        let start = Instant::now();

        file.seek(SeekFrom::Start(offset))?;
        file.write_all(&buffer)?;

        random_write.push(start.elapsed().as_secs_f64() * 1000.0);
    }

    file.sync_all()?;

    println!("Test size: 64 MiB");
    println!("Block size: 4 KiB");
    println!("Operations: {}", OPERATIONS);

    report("Random read latency", &random_read);
    report("Random write latency", &random_write);

    Ok(())
}

fn main() {
    let result = run();

    // Clean up even when the benchmark returns an error.
    if let Err(error) = result {
        eprintln!("Benchmark error: {}", error);
    }

    if let Err(error) = std::fs::remove_file(FILE_NAME) {
        if error.kind() != std::io::ErrorKind::NotFound {
            eprintln!("Cleanup warning: {}", error);
        }
    }
}
