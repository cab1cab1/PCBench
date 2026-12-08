use crate::protocol::BenchmarkResult;
use rusqlite::{params, Connection};
use serde::Serialize;

pub struct Database {
    connection: Connection,
}

#[derive(Serialize)]
struct ExportRow {
    run_id: String,
    run_timestamp: String,
    system_json: String,
    benchmark: String,
    category: String,
    language: String,
    score: f64,
    unit: String,
    duration_ms: u64,
    timestamp: String,
    success: bool,
    error: Option<String>,
}

impl Database {
    pub fn new(path: &str) -> rusqlite::Result<Self> {
        let connection = Connection::open(path)?;

        let database = Self { connection };

        database.initialize()?;

        Ok(database)
    }

    fn initialize(&self) -> rusqlite::Result<()> {
        self.connection.execute_batch(
            "
            PRAGMA foreign_keys = ON;

            CREATE TABLE IF NOT EXISTS runs (
                run_id TEXT PRIMARY KEY,
                timestamp TEXT NOT NULL,
                system_json TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS benchmark_results (
                id TEXT PRIMARY KEY,
                run_id TEXT,
                benchmark TEXT NOT NULL,
                category TEXT NOT NULL,
                language TEXT NOT NULL,
                score REAL NOT NULL,
                unit TEXT NOT NULL,
                duration_ms INTEGER NOT NULL,
                timestamp TEXT NOT NULL,
                success INTEGER NOT NULL,
                error TEXT,
                FOREIGN KEY(run_id) REFERENCES runs(run_id)
            );
            "
        )?;

        // Migrate databases created by earlier PCBench versions.
        let has_run_id: bool = {
            let mut statement =
                self.connection.prepare("PRAGMA table_info(benchmark_results)")?;

            let columns = statement.query_map([], |row| {
                row.get::<_, String>(1)
            })?;

            let mut found = false;

            for column in columns {
                if column? == "run_id" {
                    found = true;
                    break;
                }
            }

            found
        };

        if !has_run_id {
            self.connection.execute(
                "ALTER TABLE benchmark_results ADD COLUMN run_id TEXT",
                [],
            )?;
        }

        self.connection.execute(
            "CREATE INDEX IF NOT EXISTS idx_results_run_id
             ON benchmark_results(run_id)",
            [],
        )?;

        Ok(())
    }

    pub fn create_run(
        &self,
        run_id: &str,
        timestamp: &str,
        system_json: &str,
    ) -> rusqlite::Result<()> {
        self.connection.execute(
            "INSERT INTO runs (run_id, timestamp, system_json)
             VALUES (?1, ?2, ?3)",
            params![run_id, timestamp, system_json],
        )?;

        Ok(())
    }

    pub fn insert_result(
        &self,
        run_id: &str,
        result: &BenchmarkResult,
    ) -> rusqlite::Result<()> {
        self.connection.execute(
            "
            INSERT INTO benchmark_results (
                id, run_id, benchmark, category, language,
                score, unit, duration_ms, timestamp, success, error
            )
            VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11)
            ",
            params![
                result.id.to_string(),
                run_id,
                result.benchmark,
                result.category,
                result.language,
                result.score,
                result.unit,
                result.duration_ms,
                result.timestamp.to_rfc3339(),
                result.success,
                result.error
            ],
        )?;

        Ok(())
    }

    pub fn history(&self, run_id: Option<&str>) -> rusqlite::Result<()> {
        if let Some(run_id) = run_id {
            let mut statement = self.connection.prepare(
                "SELECT run_id, timestamp, system_json
                 FROM runs WHERE run_id = ?1"
            )?;

            let mut rows = statement.query([run_id])?;

            let Some(row) = rows.next()? else {
                println!("No run found with ID: {run_id}");
                return Ok(());
            };

            let id: String = row.get(0)?;
            let timestamp: String = row.get(1)?;
            let system: String = row.get(2)?;

            println!("Run: {id}");
            println!("Timestamp: {timestamp}");
            println!("System: {system}");

            let mut results = self.connection.prepare(
                "SELECT benchmark, category, language, score, unit,
                        duration_ms, success
                 FROM benchmark_results WHERE run_id = ?1"
            )?;

            let entries = results.query_map([run_id], |row| {
                Ok((
                    row.get::<_, String>(0)?,
                    row.get::<_, String>(1)?,
                    row.get::<_, String>(2)?,
                    row.get::<_, f64>(3)?,
                    row.get::<_, String>(4)?,
                    row.get::<_, u64>(5)?,
                    row.get::<_, bool>(6)?,
                ))
            })?;

            println!("\nBenchmark results:");

            for entry in entries {
                let (name, category, language, score, unit, duration, success) =
                    entry?;

                println!(
                    "- {name} [{category}] ({language}): \
                     {score:.2} {unit}, {duration} ms, success={success}"
                );
            }
        } else {
            let mut statement = self.connection.prepare(
                "SELECT run_id, timestamp
                 FROM runs ORDER BY timestamp DESC"
            )?;

            let entries = statement.query_map([], |row| {
                Ok((
                    row.get::<_, String>(0)?,
                    row.get::<_, String>(1)?,
                ))
            })?;

            println!("PCBench Run History");
            println!("-------------------");

            let mut found = false;

            for entry in entries {
                found = true;
                let (id, timestamp) = entry?;

                println!("{id}  {timestamp}");
            }

            if !found {
                println!("No benchmark runs recorded yet.");
            }
        }

        Ok(())
    }

    fn export_rows(&self) -> rusqlite::Result<Vec<ExportRow>> {
        let mut statement = self.connection.prepare(
            "
            SELECT
                r.run_id,
                r.timestamp,
                r.system_json,
                b.benchmark,
                b.category,
                b.language,
                b.score,
                b.unit,
                b.duration_ms,
                b.timestamp,
                b.success,
                b.error
            FROM benchmark_results b
            LEFT JOIN runs r ON b.run_id = r.run_id
            ORDER BY r.timestamp, b.timestamp
            "
        )?;

        let rows = statement.query_map([], |row| {
            Ok(ExportRow {
                run_id: row.get::<_, Option<String>>(0)?
                    .unwrap_or_else(|| "legacy-unassigned".to_string()),
                run_timestamp: row.get::<_, Option<String>>(1)?
                    .unwrap_or_default(),
                system_json: row.get::<_, Option<String>>(2)?
                    .unwrap_or_default(),
                benchmark: row.get(3)?,
                category: row.get(4)?,
                language: row.get(5)?,
                score: row.get(6)?,
                unit: row.get(7)?,
                duration_ms: row.get(8)?,
                timestamp: row.get(9)?,
                success: row.get(10)?,
                error: row.get(11)?,
            })
        })?;

        rows.collect()
    }

    pub fn export_json(&self, path: &str) -> Result<(), Box<dyn std::error::Error>> {
        let rows = self.export_rows()?;
        let json = serde_json::to_string_pretty(&rows)?;

        if let Some(parent) = std::path::Path::new(path).parent() {
            std::fs::create_dir_all(parent)?;
        }

        std::fs::write(path, json)?;
        println!("JSON export saved: {path}");

        Ok(())
    }

    pub fn export_csv(&self, path: &str) -> Result<(), Box<dyn std::error::Error>> {
        let rows = self.export_rows()?;

        if let Some(parent) = std::path::Path::new(path).parent() {
            std::fs::create_dir_all(parent)?;
        }

        let mut writer = csv::Writer::from_path(path)?;

        for row in rows {
            writer.serialize(row)?;
        }

        writer.flush()?;
        println!("CSV export saved: {path}");

        Ok(())
    }
}