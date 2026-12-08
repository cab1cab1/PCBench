.section .text
.global read_timestamp
.type read_timestamp, @function

read_timestamp:
    lfence
    rdtsc

    shl $32, %rdx
    or  %rdx, %rax

    lfence
    ret

.size read_timestamp, .-read_timestamp

.section .note.GNU-stack,"",@progbits
