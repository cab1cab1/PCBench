#define _POSIX_C_SOURCE 200809L

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>

#define FILE_NAME "pcbench_sata_sustained.tmp"
#define BLOCK_SIZE (4 * 1024 * 1024)
#define TEST_SECONDS 30
#define INTERVAL_SECONDS 3

static double now_seconds(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);

    return (double)ts.tv_sec +
           (double)ts.tv_nsec / 1e9;
}

static int write_all(int fd, const void *buffer, size_t size)
{
    const unsigned char *ptr = buffer;

    while (size > 0) {
        ssize_t written = write(fd, ptr, size);

        if (written < 0) {
            if (errno == EINTR)
                continue;

            return -1;
        }

        if (written == 0)
            return -1;

        ptr += written;
        size -= (size_t)written;
    }

    return 0;
}

int main(void)
{
    int fd;
    unsigned char *buffer;
    double start, interval_start, elapsed;
    double interval_bytes = 0;
    double total_bytes = 0;
    double total_time = 0;
    double min_speed = 1e30;
    double max_speed = 0;
    double speed;
    unsigned int interval = 0;

    printf("PCBench SATA Sustained Throughput\n");
    printf("---------------------------------\n");

    fd = open(FILE_NAME, O_CREAT | O_EXCL | O_WRONLY, 0600);

    if (fd < 0) {
        perror("Could not create test file");
        return 1;
    }

    buffer = malloc(BLOCK_SIZE);

    if (!buffer) {
        perror("Memory allocation failed");
        close(fd);
        unlink(FILE_NAME);
        return 1;
    }

    memset(buffer, 0xA5, BLOCK_SIZE);

    start = now_seconds();
    interval_start = start;

    while (now_seconds() - start < TEST_SECONDS) {
        if (write_all(fd, buffer, BLOCK_SIZE) != 0) {
            perror("Write failed");
            free(buffer);
            close(fd);
            unlink(FILE_NAME);
            return 1;
        }

        interval_bytes += BLOCK_SIZE;
        total_bytes += BLOCK_SIZE;

        elapsed = now_seconds() - interval_start;

        if (elapsed >= INTERVAL_SECONDS) {
            speed = interval_bytes / elapsed / (1024.0 * 1024.0);

            printf("Interval %u: %.2f MiB/s\n",
                   ++interval, speed);

            if (speed < min_speed)
                min_speed = speed;

            if (speed > max_speed)
                max_speed = speed;

            total_time += elapsed;
            interval_bytes = 0;
            interval_start = now_seconds();
        }
    }

    /* Flush data to the storage device before final reporting. */
    if (fsync(fd) != 0) {
        perror("Storage flush failed");
    }

    elapsed = now_seconds() - interval_start;

    if (elapsed > 0 && interval_bytes > 0) {
        speed = interval_bytes / elapsed / (1024.0 * 1024.0);

        printf("Final interval: %.2f MiB/s\n", speed);

        if (speed < min_speed)
            min_speed = speed;

        if (speed > max_speed)
            max_speed = speed;

        total_time += elapsed;
    }

    close(fd);
    free(buffer);

    printf("\nSummary\n");
    printf("Total written: %.2f MiB\n",
           total_bytes / (1024.0 * 1024.0));

    printf("Average speed: %.2f MiB/s\n",
           total_time > 0
               ? total_bytes / total_time / (1024.0 * 1024.0)
               : 0);

    printf("Minimum speed: %.2f MiB/s\n",
           min_speed == 1e30 ? 0 : min_speed);

    printf("Maximum speed: %.2f MiB/s\n", max_speed);

    if (unlink(FILE_NAME) != 0)
        perror("Could not remove temporary file");

    return 0;
}
