
use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

#[derive(Debug, Serialize, Deserialize)]
pub struct BenchmarkResult {
    pub id: Uuid,
    pub benchmark: String,
    pub category: String,
    pub language: String,
    pub score: f64,
    pub unit: String,
    pub duration_ms: u64,
    pub timestamp: DateTime<Utc>,
    pub success: bool,
    pub error: Option<String>,
}

impl BenchmarkResult {
    pub fn new(
        benchmark: &str,
        category: &str,
        language: &str,
        score: f64,
        unit: &str,
        duration_ms: u64,
    ) -> Self {
        Self {
            id: Uuid::new_v4(),
            benchmark: benchmark.to_string(),
            category: category.to_string(),
            language: language.to_string(),
            score,
            unit: unit.to_string(),
            duration_ms,
            timestamp: Utc::now(),
            success: true,
            error: None,
        }
    }

    pub fn failed(
        benchmark: &str,
        category: &str,
        language: &str,
        error: String,
    ) -> Self {
        Self {
            id: Uuid::new_v4(),
            benchmark: benchmark.to_string(),
            category: category.to_string(),
            language: language.to_string(),
            score: 0.0,
            unit: "none".to_string(),
            duration_ms: 0,
            timestamp: Utc::now(),
            success: false,
            error: Some(error),
        }
    }
}
