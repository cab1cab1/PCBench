package main

import (
	"encoding/json"
	"fmt"
	"time"
)

type BenchmarkResult struct {
	Benchmark  string  `json:"benchmark"`
	Category   string  `json:"category"`
	Language   string  `json:"language"`
	Score      float64 `json:"score"`
	Unit       string  `json:"unit"`
	DurationMs int64   `json:"duration_ms"`
	Checksum   uint64  `json:"checksum"`
	Success    bool    `json:"success"`
}

func main() {
	const iterations uint64 = 50_000_000

	start := time.Now()

	var value uint64

	for i := uint64(0); i < iterations; i++ {
		value += i
		value = value*31 + 7
	}

	elapsed := time.Since(start)

	seconds := elapsed.Seconds()

	var score float64

	if seconds > 0 {
		score = float64(iterations) / seconds
	}

	result := BenchmarkResult{
		Benchmark:  "Go Integer Workload",
		Category:   "CPU",
		Language:   "Go",
		Score:      score,
		Unit:       "iterations/sec",
		DurationMs: elapsed.Milliseconds(),
		Checksum:   value,
		Success:    true,
	}

	output, err := json.Marshal(result)
	if err != nil {
		panic(err)
	}

	fmt.Println(string(output))
}