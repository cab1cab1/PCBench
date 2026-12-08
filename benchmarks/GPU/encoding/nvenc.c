#define _POSIX_C_SOURCE 200809L

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>
#include <sys/stat.h>
#include <time.h>

#define ENCODER "h264_nvenc"
#define WARMUP_FRAMES 120
#define TEST_FRAMES 600
#define MEASURED_RUNS 3
#define OUTPUT_FILE "pcbench_nvenc.mp4"

static void fail(const char *message) {
    perror(message);
    exit(EXIT_FAILURE);
}

static double get_time(void) {
    struct timespec ts;

    if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0)
        fail("clock_gettime");

    return ts.tv_sec + ts.tv_nsec / 1e9;
}

static int encode_video(int frames, const char *output) {
    char frame_count[32];
    snprintf(frame_count, sizeof(frame_count), "%d", frames);

    char *args[] = {
        "ffmpeg",
        "-hide_banner",
        "-loglevel", "error",
        "-f", "lavfi",
        "-i", "testsrc2=size=1920x1080:rate=60",
        "-frames:v", frame_count,
        "-an",
        "-c:v", ENCODER,
        "-preset", "p4",
        "-b:v", "8M",
        "-pix_fmt", "yuv420p",
        "-y",
        (char *)output,
        NULL
    };

    pid_t pid = fork();

    if (pid < 0)
        fail("fork");

    if (pid == 0) {
        execvp("ffmpeg", args);
        perror("execvp");
        _exit(127);
    }

    int status;

    if (waitpid(pid, &status, 0) < 0)
        fail("waitpid");

    return WIFEXITED(status) && WEXITSTATUS(status) == 0;
}

static double median(double values[MEASURED_RUNS]) {
    double sorted[MEASURED_RUNS];

    memcpy(sorted, values, sizeof(sorted));

    for (int i = 0; i < MEASURED_RUNS; i++) {
        for (int j = i + 1; j < MEASURED_RUNS; j++) {
            if (sorted[j] < sorted[i]) {
                double temp = sorted[i];
                sorted[i] = sorted[j];
                sorted[j] = temp;
            }
        }
    }

    return sorted[MEASURED_RUNS / 2];
}

int main(void) {
    printf("PCBench NVENC benchmark\n");

    printf("Warming up encoder...\n");

    if (!encode_video(WARMUP_FRAMES, "/tmp/pcbench_warmup.mp4")) {
        fprintf(stderr,
                "NVENC warm-up failed. Check FFmpeg and NVIDIA driver support.\n");
        return EXIT_FAILURE;
    }

    double scores[MEASURED_RUNS];

    for (int i = 0; i < MEASURED_RUNS; i++) {
        printf("Encoding run %d/%d...\n",
               i + 1, MEASURED_RUNS);

        double start = get_time();

        if (!encode_video(TEST_FRAMES, OUTPUT_FILE)) {
            fprintf(stderr, "Encoding failed.\n");
            return EXIT_FAILURE;
        }

        double end = get_time();
        double duration = end - start;

        scores[i] = TEST_FRAMES / duration;
    }

    struct stat file_info;

    if (stat(OUTPUT_FILE, &file_info) != 0)
        fail("stat");

    double result = median(scores);

    printf("{\n");
    printf("  \"benchmark\": \"NVENC Video Encoding\",\n");
    printf("  \"category\": \"GPU\",\n");
    printf("  \"codec\": \"H.264\",\n");
    printf("  \"encoder\": \"%s\",\n", ENCODER);
    printf("  \"resolution\": \"1920x1080\",\n");
    printf("  \"frames_encoded\": %d,\n", TEST_FRAMES);
    printf("  \"median_fps\": %.2f,\n", result);
    printf("  \"output_size_bytes\": %lld,\n",
           (long long)file_info.st_size);
    printf("  \"success\": true\n");
    printf("}\n");

    return EXIT_SUCCESS;
}
