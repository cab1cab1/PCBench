mod benchmark;
mod cli;
mod cpu_benchmark;
mod database;
mod protocol;
mod registry;
mod runner;

use chrono::{DateTime, Utc};
use clap::Parser;
use serde::Serialize;
use sysinfo::System;
use uuid::Uuid;

use cli::{Cli, Commands};
use cpu_benchmark::CpuIntegerBenchmark;
use database::Database;
use protocol::BenchmarkResult;
use registry::BenchmarkRegistry;

#[derive(Serialize)]
struct SystemInfo {
    operating_system: String,
    kernel_version: String,
    hostname: String,
    cpu_name: String,
    logical_processors: usize,
    total_memory_bytes: u64,
}

#[derive(Serialize)]
struct PcBenchReport {
    application: String,
    version: String,
    run_id: Uuid,
    timestamp: DateTime<Utc>,
    system: SystemInfo,
    benchmarks: Vec<BenchmarkResult>,
}

fn detect_system() -> SystemInfo {
    let mut system = System::new_all();
    system.refresh_all();

    let cpu_name = system
        .cpus()
        .first()
        .map(|cpu| cpu.brand().to_string())
        .unwrap_or_else(|| "Unknown CPU".to_string());

    SystemInfo {
        operating_system: System::long_os_version()
            .unwrap_or_else(|| "Unknown OS".to_string()),
        kernel_version: System::kernel_version()
            .unwrap_or_else(|| "Unknown kernel".to_string()),
        hostname: System::host_name()
            .unwrap_or_else(|| "Unknown hostname".to_string()),
        cpu_name,
        logical_processors: system.cpus().len(),
        total_memory_bytes: system.total_memory(),
    }
}

fn build_registry() -> BenchmarkRegistry {
    let mut registry = BenchmarkRegistry::new();
    registry.register(CpuIntegerBenchmark);

    match runner::load_external_benchmarks() {
        Ok(external) => {
            for benchmark in external {
                registry.register(benchmark);
            }
        }
        Err(error) => {
            eprintln!("Note: external benchmarks unavailable: {error}");
        }
    }

    registry
}

fn show_info() {
    let info = detect_system();

    println!("PCBench System Information");
    println!("--------------------------");
    println!("OS: {}", info.operating_system);
    println!("Kernel: {}", info.kernel_version);
    println!("Hostname: {}", info.hostname);
    println!("CPU: {}", info.cpu_name);
    println!("Logical processors: {}", info.logical_processors);
    println!(
        "RAM: {:.2} GiB",
        info.total_memory_bytes as f64 / 1_073_741_824.0
    );
}

fn run_benchmarks(
    category: Option<&str>,
    language: Option<&str>,
) -> Result<(), Box<dyn std::error::Error>> {
    let system = detect_system();
    let registry = build_registry();

    let results = registry.run_filtered(category, language);

    if results.is_empty() {
        println!("No benchmarks found for that category.");
        return Ok(());
    }

    let report = PcBenchReport {
        application: "PCBench".to_string(),
        version: env!("CARGO_PKG_VERSION").to_string(),
        run_id: Uuid::new_v4(),
        timestamp: Utc::now(),
        system,
        benchmarks: results,
    };

    std::fs::create_dir_all("results")?;

    let run_id = report.run_id.to_string();
    let json_path = format!("results/{run_id}.json");
    let json = serde_json::to_string_pretty(&report)?;

    std::fs::write(&json_path, json)?;
    println!("\nJSON report saved: {json_path}");

    let database = Database::new("results/pcbench.db")?;

    let system_json = serde_json::to_string(&report.system)?;

    database.create_run(
        &run_id,
        &report.timestamp.to_rfc3339(),
        &system_json,
    )?;

    for result in &report.benchmarks {
        database.insert_result(&run_id, result)?;
    }

    println!("SQLite history updated.");

    Ok(())
}

fn show_history(run_id: Option<&str>) -> Result<(), Box<dyn std::error::Error>> {
    let database = Database::new("results/pcbench.db")?;
    database.history(run_id)?;
    Ok(())
}

fn export_results(
    output: &str,
    format: &str,
) -> Result<(), Box<dyn std::error::Error>> {
    let database = Database::new("results/pcbench.db")?;

    match format {
        "json" => database.export_json(output)?,
        "csv" => database.export_csv(output)?,
        _ => return Err(format!("Unsupported export format: {format}").into()),
    }

    Ok(())
}

fn main() {
    let cli = Cli::parse();

    let result = match cli.command {
        Some(Commands::Info) => {
            show_info();
            Ok(())
        }

        Some(Commands::List) => {
            build_registry().list();
            Ok(())
        }

        Some(Commands::Run { category, language }) => {
            run_benchmarks(category.as_deref(), language.as_deref())
        }

        Some(Commands::History { run_id }) => {
            show_history(run_id.as_deref())
        }

        Some(Commands::Export { output, format }) => {
            export_results(&output, &format)
        }

        None => {
            println!("PCBench v{}", env!("CARGO_PKG_VERSION"));
            println!("Use --help to see available commands.");
            Ok(())
        }
    };

    if let Err(error) = result {
        eprintln!("PCBench error: {error}");
        std::process::exit(1);
    }
}