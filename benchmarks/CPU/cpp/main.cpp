#include <chrono>
#include <cstdint>
#include <iostream>

int main() {
    constexpr std::uint64_t iterations = 50'000'000;

    const auto start = std::chrono::steady_clock::now();

    std::uint64_t value = 0;

    for (std::uint64_t i = 0; i < iterations; ++i) {
        value = value + i;
        value = value * 31 + 7;
    }

    const auto end = std::chrono::steady_clock::now();

    const auto elapsed =
        std::chrono::duration_cast<std::chrono::milliseconds>(
            end - start
        ).count();

    const double seconds =
        std::chrono::duration<double>(end - start).count();

    const double score =
        seconds > 0.0 ? iterations / seconds : 0.0;

    // Prevent the result from being discarded.
    std::cout
        << "{\"benchmark\":\"C++ Integer Workload\","
        << "\"category\":\"CPU\","
        << "\"language\":\"C++\","
        << "\"score\":" << score << ","
        << "\"unit\":\"iterations/sec\","
        << "\"duration_ms\":" << elapsed << ","
        << "\"checksum\":" << value << ","
        << "\"success\":true}\n";

    return 0;
}