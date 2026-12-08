#include <algorithm>
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <random>
#include <string>
#include <vector>

using Clock = std::chrono::steady_clock;

constexpr std::size_t BLOCK_SIZE = 4096;
constexpr std::size_t FILE_SIZE = 256ULL * 1024 * 1024;
constexpr std::size_t OPERATIONS = 20000;

const std::string FILE_NAME = "pcbench_nvme_random.tmp";

double percentile(std::vector<double> values, double p) {
    std::sort(values.begin(), values.end());

    const std::size_t index =
        static_cast<std::size_t>(p * (values.size() - 1));

    return values[index];
}

int main() {
    std::cout << "PCBench NVMe Random I/O Benchmark\n";
    std::cout << "----------------------------------\n";

    std::fstream file(
        FILE_NAME,
        std::ios::binary |
        std::ios::in |
        std::ios::out |
        std::ios::trunc
    );

    if (!file) {
        std::cerr << "ERROR: Could not create test file.\n";
        return 1;
    }

    std::vector<char> buffer(BLOCK_SIZE, 'P');

    // Initialize the test file.
    for (std::size_t offset = 0;
         offset < FILE_SIZE;
         offset += BLOCK_SIZE) {

        file.write(buffer.data(), BLOCK_SIZE);

        if (!file) {
            std::cerr << "ERROR: Initialization failed.\n";
            return 1;
        }
    }

    file.flush();

    if (!file) {
        std::cerr << "ERROR: Initial flush failed.\n";
        return 1;
    }

    std::mt19937_64 rng(std::random_device{}());

    std::uniform_int_distribution<std::size_t> distribution(
        0,
        FILE_SIZE / BLOCK_SIZE - 1
    );

    std::vector<std::size_t> offsets(OPERATIONS);

    for (auto& offset : offsets) {
        offset = distribution(rng) * BLOCK_SIZE;
    }

    std::vector<double> read_latencies;
    std::vector<double> write_latencies;

    read_latencies.reserve(OPERATIONS);
    write_latencies.reserve(OPERATIONS);

    // Random read test.
    for (const auto offset : offsets) {
        const auto start = Clock::now();

        file.clear();
        file.seekg(static_cast<std::streamoff>(offset));
        file.read(buffer.data(), BLOCK_SIZE);

        if (!file) {
            std::cerr << "ERROR: Random read failed.\n";
            return 1;
        }

        const auto end = Clock::now();

        const double ms =
            std::chrono::duration<double, std::milli>(
                end - start
            ).count();

        read_latencies.push_back(ms);
    }

    // Random write test.
    for (const auto offset : offsets) {
        const auto start = Clock::now();

        file.clear();
        file.seekp(static_cast<std::streamoff>(offset));
        file.write(buffer.data(), BLOCK_SIZE);

        if (!file) {
            std::cerr << "ERROR: Random write failed.\n";
            return 1;
        }

        const auto end = Clock::now();

        const double ms =
            std::chrono::duration<double, std::milli>(
                end - start
            ).count();

        write_latencies.push_back(ms);
    }

    file.flush();

    if (!file) {
        std::cerr << "ERROR: Final flush failed.\n";
        return 1;
    }

    auto average = [](const std::vector<double>& values) {
        double sum = 0;

        for (double value : values) {
            sum += value;
        }

        return sum / values.size();
    };

    const double read_avg = average(read_latencies);
    const double write_avg = average(write_latencies);

    const double read_iops =
        read_avg > 0 ? 1000.0 / read_avg : 0;

    const double write_iops =
        write_avg > 0 ? 1000.0 / write_avg : 0;

    std::cout << std::fixed << std::setprecision(3);

    std::cout << "Test file:       256 MiB\n";
    std::cout << "Block size:      4 KiB\n";
    std::cout << "Operations:      " << OPERATIONS << "\n\n";

    std::cout << "Random reads:\n";
    std::cout << "  IOPS:          " << read_iops << "\n";
    std::cout << "  Average:       " << read_avg << " ms\n";
    std::cout << "  P95:           "
              << percentile(read_latencies, 0.95) << " ms\n";

    std::cout << "\nRandom writes:\n";
    std::cout << "  IOPS:          " << write_iops << "\n";
    std::cout << "  Average:       " << write_avg << " ms\n";
    std::cout << "  P95:           "
              << percentile(write_latencies, 0.95) << " ms\n";

    file.close();

    std::remove(FILE_NAME.c_str());

    return 0;
}
