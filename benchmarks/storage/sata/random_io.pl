#!/usr/bin/env perl

use strict;
use warnings;
use Time::HiRes qw(time);
use Fcntl qw(:DEFAULT);
use IO::Handle;

my $filename = "pcbench_sata_random.tmp";
my $file_size = 256 * 1024 * 1024;
my $block_size = 4096;
my $operations = 20_000;

print "PCBench SATA Random I/O Benchmark\n";
print "---------------------------------\n";

sysopen(my $file, $filename, O_CREAT | O_EXCL | O_RDWR)
    or die "Cannot create test file: $!\n";

binmode($file);

# Initialize the file with data.
my $buffer = "P" x $block_size;

for (my $offset = 0; $offset < $file_size; $offset += $block_size) {
    sysseek($file, $offset, 0) == $offset
        or die "Seek failed: $!\n";

    syswrite($file, $buffer) == $block_size
        or die "Initialization write failed: $!\n";
}

$file->sync() or die "Initial flush failed: $!\n";

# Random read benchmark.
my $read_start = time();

for (1 .. $operations) {
    my $offset = int(rand($file_size / $block_size)) * $block_size;

    sysseek($file, $offset, 0) >= 0
        or die "Read seek failed: $!\n";

    my $data = "";
    sysread($file, $data, $block_size) == $block_size
        or die "Read failed: $!\n";
}

my $read_elapsed = time() - $read_start;

# Random write benchmark.
my $write_start = time();

for (1 .. $operations) {
    my $offset = int(rand($file_size / $block_size)) * $block_size;

    sysseek($file, $offset, 0) >= 0
        or die "Write seek failed: $!\n";

    syswrite($file, $buffer) == $block_size
        or die "Write failed: $!\n";
}

$file->sync() or die "Write flush failed: $!\n";

my $write_elapsed = time() - $write_start;

close($file);

# Calculate IOPS.
my $read_iops = $read_elapsed > 0
    ? $operations / $read_elapsed : 0;

my $write_iops = $write_elapsed > 0
    ? $operations / $write_elapsed : 0;

print "File size:       256 MiB\n";
print "Block size:      4 KiB\n";
print "Operations:      $operations per test\n";
printf "Random reads:    %.2f IOPS\n", $read_iops;
printf "Random writes:   %.2f IOPS\n", $write_iops;
printf "Read latency:    %.3f ms/op\n",
    1000 * $read_elapsed / $operations;
printf "Write latency:   %.3f ms/op\n",
    1000 * $write_elapsed / $operations;

unlink($filename)
    or warn "Could not remove temporary file: $!\n";

print "Temporary file cleaned up.\n";
