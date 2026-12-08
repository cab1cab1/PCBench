#include <cuda_runtime.h>
#include <cstdio>
#include <cstdlib>
#include <cstdint>

#define ELEMENTS (1 << 22)
#define ITERATIONS 256
#define WARMUP_RUNS 2
#define MEASURED_RUNS 5

#define CUDA_CHECK(call) do { \
    cudaError_t err = (call); \
    if (err != cudaSuccess) { \
        fprintf(stderr, "CUDA error: %s\n", \
                cudaGetErrorString(err)); \
        return EXIT_FAILURE; \
    } \
} while (0)

__global__ void workload(float *output, int iterations) {
    unsigned int id = blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= ELEMENTS) return;

    float value = (float)(id + 1);

    for (int i = 0; i < iterations; i++) {
        value = value * 1.000001f + 0.000001f;
    }

    output[id] = value;
}

static int compare_double(const void *a, const void *b) {
    double x = *(const double *)a;
    double y = *(const double *)b;
    return (x > y) - (x < y);
}

int main(void) {
    int device_count = 0;
    CUDA_CHECK(cudaGetDeviceCount(&device_count));

    if (device_count == 0) {
        fprintf(stderr, "No CUDA GPU detected.\n");
        return EXIT_FAILURE;
    }

    cudaDeviceProp properties;
    CUDA_CHECK(cudaGetDeviceProperties(&properties, 0));

    float *device_output = nullptr;
    float *host_output = (float *)malloc(ELEMENTS * sizeof(float));

    if (!host_output) return EXIT_FAILURE;

    CUDA_CHECK(cudaMalloc(
        &device_output, ELEMENTS * sizeof(float)
    ));

    const int block_sizes[] = {64, 128, 256, 512};

    printf("{\n");
    printf("  \"benchmark\": \"CUDA Thread Configuration\",\n");
    printf("  \"category\": \"GPU\",\n");
    printf("  \"device\": \"%s\",\n", properties.name);
    printf("  \"results\": [\n");

    for (int b = 0; b < 4; b++) {
        int threads = block_sizes[b];
        int blocks = (ELEMENTS + threads - 1) / threads;

        for (int i = 0; i < WARMUP_RUNS; i++) {
            workload<<<blocks, threads>>>(
                device_output, ITERATIONS
            );
            CUDA_CHECK(cudaGetLastError());
        }

        CUDA_CHECK(cudaDeviceSynchronize());

        double times[MEASURED_RUNS];

        for (int i = 0; i < MEASURED_RUNS; i++) {
            cudaEvent_t start, stop;

            CUDA_CHECK(cudaEventCreate(&start));
            CUDA_CHECK(cudaEventCreate(&stop));

            CUDA_CHECK(cudaEventRecord(start));

            workload<<<blocks, threads>>>(
                device_output, ITERATIONS
            );

            CUDA_CHECK(cudaGetLastError());
            CUDA_CHECK(cudaEventRecord(stop));
            CUDA_CHECK(cudaEventSynchronize(stop));

            float milliseconds = 0.0f;

            CUDA_CHECK(cudaEventElapsedTime(
                &milliseconds, start, stop
            ));

            times[i] = milliseconds;

            CUDA_CHECK(cudaEventDestroy(start));
            CUDA_CHECK(cudaEventDestroy(stop));
        }

        CUDA_CHECK(cudaMemcpy(
            host_output,
            device_output,
            ELEMENTS * sizeof(float),
            cudaMemcpyDeviceToHost
        ));

        for (int i = 0; i < ELEMENTS; i++) {
            if (!(host_output[i] > 0.0f)) {
                fprintf(stderr, "Validation failed.\n");
                return EXIT_FAILURE;
            }
        }

        qsort(times, MEASURED_RUNS, sizeof(double), compare_double);

        double median_ms = times[MEASURED_RUNS / 2];
        double throughput =
            (double)ELEMENTS / (median_ms / 1000.0);

        printf("    {\n");
        printf("      \"threads_per_block\": %d,\n", threads);
        printf("      \"blocks\": %d,\n", blocks);
        printf("      \"median_time_ms\": %.4f,\n", median_ms);
        printf("      \"elements_per_second\": %.2f,\n",
               throughput);
        printf("      \"validation\": true\n");
        printf("    }%s\n", b == 3 ? "" : ",");
    }

    printf("  ]\n");
    printf("}\n");

    CUDA_CHECK(cudaFree(device_output));
    free(host_output);

    return EXIT_SUCCESS;
}
