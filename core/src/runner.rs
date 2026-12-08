//! Runs benchmarks written in other languages.
//!
//! Each external benchmark is a program that prints one JSON object to
//! stdout. The list of programs, and how to build/run them, lives in
//! `configs/benchmarks.json`.
//!
//! Shared output schema (the CPU benchmarks already follow it):
//!   required: a numeric score field (`score` by default) and a `unit`
//!   optional: `duration_ms` (or `elapsed_seconds`), anything else is ignored
//!   A program can also report `success: false`, `passed: false`, or
//!   `supported: false`; each becomes a failed result in the report.
//!
//! A manifest entry can set `score_field` and `unit` to pull a metric out of
//! a program that prints its own raw format (e.g. `latency_ns`), so those
//! programs don't need to be rewritten.

use std::io::Read;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::thread;
use std::time::{Duration, Instant};

use serde::Deserialize;
use serde_json::Value;

use crate::benchmark::Benchmark;
use crate::protocol::BenchmarkResult;

const MANIFEST_PATH: &str = "configs/benchmarks.json";
const DEFAULT_TIMEOUT_SECONDS: u64 = 300;

#[derive(Debug, Deserialize)]
struct Manifest {
    benchmarks: Vec<ManifestEntry>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct ManifestEntry {
    pub id: String,
    pub name: String,
    pub category: String,
    pub language: String,

    /// Directory of the benchmark, relative to the repository root.
    pub dir: String,

    /// Optional build command, run in `dir` before the benchmark.
    #[serde(default)]
    pub build: Option<Vec<String>>,

    /// Command that runs the benchmark, executed in `dir`.
    pub run: Vec<String>,

    #[serde(default)]
    pub timeout_seconds: Option<u64>,

    /// JSON field holding the score. Defaults to `score`.
    #[serde(default)]
    pub score_field: Option<String>,

    /// Unit override. Defaults to the program's own `unit` field.
    #[serde(default)]
    pub unit: Option<String>,
}

pub struct ExternalBenchmark {
    entry: ManifestEntry,
    root: PathBuf,
}

impl Benchmark for ExternalBenchmark {
    fn name(&self) -> &str {
        &self.entry.name
    }

    fn category(&self) -> &str {
        &self.entry.category
    }

    fn language(&self) -> &str {
        &self.entry.language
    }

    fn run(&self) -> Result<BenchmarkResult, String> {
        let dir = self.root.join(&self.entry.dir);

        if !dir.is_dir() {
            return Err(format!(
                "benchmark directory not found: {}",
                dir.display()
            ));
        }

        let timeout = Duration::from_secs(
            self.entry
                .timeout_seconds
                .unwrap_or(DEFAULT_TIMEOUT_SECONDS),
        );

        if let Some(build) = &self.entry.build {
            run_command(build, &dir, timeout)
                .map_err(|error| format!("build failed: {error}"))?;
        }

        let started = Instant::now();

        let stdout = run_command(&self.entry.run, &dir, timeout)
            .map_err(|error| format!("run failed: {error}"))?;

        let wall_ms = started.elapsed().as_millis() as u64;

        self.parse_output(&stdout, wall_ms)
    }
}

impl ExternalBenchmark {
    fn parse_output(
        &self,
        stdout: &str,
        wall_ms: u64,
    ) -> Result<BenchmarkResult, String> {
        let json = find_json_object(stdout).ok_or_else(|| {
            "no JSON object found in the program's output".to_string()
        })?;

        if json.get("supported").and_then(Value::as_bool) == Some(false) {
            return Err("not supported on this system".to_string());
        }

        if json.get("passed").and_then(Value::as_bool) == Some(false) {
            return Err("benchmark reported failure (passed = false)"
                .to_string());
        }

        if json.get("success").and_then(Value::as_bool) == Some(false) {
            let message = json
                .get("error")
                .and_then(Value::as_str)
                .unwrap_or("benchmark reported failure");

            return Err(message.to_string());
        }

        let field = self.entry.score_field.as_deref().unwrap_or("score");

        let score = json
            .get(field)
            .and_then(Value::as_f64)
            .ok_or_else(|| format!("output has no numeric `{field}` field"))?;

        let unit = match &self.entry.unit {
            Some(unit) => unit.clone(),
            None => json
                .get("unit")
                .and_then(Value::as_str)
                .map(str::to_string)
                .ok_or_else(|| {
                    "output has no `unit` field and the manifest sets none"
                        .to_string()
                })?,
        };

        let duration_ms = json
            .get("duration_ms")
            .and_then(Value::as_u64)
            .or_else(|| {
                json.get("elapsed_seconds")
                    .and_then(Value::as_f64)
                    .map(|seconds| (seconds * 1000.0) as u64)
            })
            .unwrap_or(wall_ms);

        Ok(BenchmarkResult::new(
            &self.entry.name,
            &self.entry.category,
            &self.entry.language,
            score,
            &unit,
            duration_ms,
        ))
    }
}

/// Finds the program's result: the last JSON object that runs to the end of
/// the output. Handles single-line JSON and pretty-printed multi-line JSON,
/// and ignores build chatter or banners printed before the result.
fn find_json_object(text: &str) -> Option<Value> {
    let mut starts: Vec<usize> = Vec::new();
    let mut offset = 0;

    for line in text.split_inclusive('\n') {
        let trimmed = line.trim_start();

        if trimmed.starts_with('{') {
            starts.push(offset + (line.len() - trimmed.len()));
        }

        offset += line.len();
    }

    // Try the latest candidate first. A nested object inside a larger
    // result is followed by more text, so it fails to parse and we move on
    // to the enclosing object.
    starts.into_iter().rev().find_map(|start| {
        serde_json::from_str::<Value>(&text[start..])
            .ok()
            .filter(|value| value.is_object())
    })
}

/// Finds the repository root: the nearest directory containing
/// `configs/benchmarks.json`. Checks `PCBENCH_HOME`, then the current
/// directory and its parents, then the executable's location.
fn find_repo_root() -> Option<PathBuf> {
    let mut candidates: Vec<PathBuf> = Vec::new();

    if let Some(home) = std::env::var_os("PCBENCH_HOME") {
        candidates.push(PathBuf::from(home));
    }

    if let Ok(cwd) = std::env::current_dir() {
        candidates.extend(cwd.ancestors().map(Path::to_path_buf));
    }

    if let Ok(exe) = std::env::current_exe() {
        candidates.extend(exe.ancestors().map(Path::to_path_buf));
    }

    candidates
        .into_iter()
        .find(|dir| dir.join(MANIFEST_PATH).is_file())
}

pub fn load_external_benchmarks() -> Result<Vec<ExternalBenchmark>, String> {
    let root = find_repo_root().ok_or_else(|| {
        format!(
            "could not find {MANIFEST_PATH} (run from the repository, \
             or set PCBENCH_HOME)"
        )
    })?;

    let path = root.join(MANIFEST_PATH);

    let text = std::fs::read_to_string(&path)
        .map_err(|error| format!("could not read {}: {error}", path.display()))?;

    let manifest: Manifest = serde_json::from_str(&text)
        .map_err(|error| format!("invalid {}: {error}", path.display()))?;

    Ok(manifest
        .benchmarks
        .into_iter()
        .map(|entry| ExternalBenchmark {
            entry,
            root: root.clone(),
        })
        .collect())
}

/// Runs a command in `dir`, killing it if it exceeds `timeout`.
/// Returns its stdout. `{exe}` in any argument becomes `.exe` on Windows
/// and nothing elsewhere; a program starting with `./` is resolved inside
/// `dir`.
fn run_command(
    args: &[String],
    dir: &Path,
    timeout: Duration,
) -> Result<String, String> {
    let expanded: Vec<String> = args
        .iter()
        .map(|arg| arg.replace("{exe}", std::env::consts::EXE_SUFFIX))
        .collect();

    let (program, rest) = expanded
        .split_first()
        .ok_or_else(|| "empty command in manifest".to_string())?;

    let program_path = match program.strip_prefix("./") {
        Some(local) => dir.join(local),
        None => PathBuf::from(program),
    };

    let mut child = Command::new(&program_path)
        .args(rest)
        .current_dir(dir)
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .map_err(|error| {
            format!(
                "could not start `{program}`: {error} \
                 (is it installed and on your PATH?)"
            )
        })?;

    // Drain both pipes on background threads so a chatty program can't
    // block on a full pipe while we wait for it to exit.
    let mut stdout_pipe = child
        .stdout
        .take()
        .ok_or_else(|| "could not capture stdout".to_string())?;
    let mut stderr_pipe = child
        .stderr
        .take()
        .ok_or_else(|| "could not capture stderr".to_string())?;

    let stdout_thread = thread::spawn(move || {
        let mut bytes = Vec::new();
        let _ = stdout_pipe.read_to_end(&mut bytes);
        String::from_utf8_lossy(&bytes).into_owned()
    });

    let stderr_thread = thread::spawn(move || {
        let mut bytes = Vec::new();
        let _ = stderr_pipe.read_to_end(&mut bytes);
        String::from_utf8_lossy(&bytes).into_owned()
    });

    let started = Instant::now();

    let status = loop {
        match child.try_wait() {
            Ok(Some(status)) => break status,
            Ok(None) => {
                if started.elapsed() >= timeout {
                    let _ = child.kill();
                    let _ = child.wait();
                    // The reader threads are left to finish on their own:
                    // a grandchild process (e.g. one started by `go run`)
                    // can keep the pipes open after the kill.
                    return Err(format!(
                        "timed out after {} seconds",
                        timeout.as_secs()
                    ));
                }

                thread::sleep(Duration::from_millis(50));
            }
            Err(error) => {
                return Err(format!("could not wait for process: {error}"));
            }
        }
    };

    let stdout = stdout_thread.join().unwrap_or_default();
    let stderr = stderr_thread.join().unwrap_or_default();

    if !status.success() {
        let detail: String = stderr
            .lines()
            .rev()
            .take(5)
            .collect::<Vec<_>>()
            .into_iter()
            .rev()
            .collect::<Vec<_>>()
            .join(" | ");

        return Err(format!("exited with {status}: {detail}"));
    }

    Ok(stdout)
}