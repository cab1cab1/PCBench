program sata_throughput
    use iso_fortran_env, only: int8, int64, real64
    implicit none

    integer, parameter :: block_size = 4 * 1024 * 1024
    integer, parameter :: blocks = 128

    integer(int8), allocatable :: buffer(:)
    integer :: unit, ios, i, j
    integer(int64) :: start_tick, end_tick, tick_rate
    integer(int64) :: checksum
    real(real64) :: write_seconds, read_seconds
    real(real64) :: write_mbps, read_mbps
    character(len=128) :: filename

    allocate(buffer(block_size))

    ! Generate a repeatable test pattern.
    do i = 1, block_size
        buffer(i) = int(mod(i, 101), int8)
    end do

    ! Create a unique temporary filename.
    call system_clock(count=start_tick)
    write(filename, '("pcbench_sata_", i0, ".tmp")') start_tick

    open(newunit=unit, file=trim(filename), status="new", &
         access="stream", form="unformatted", &
         action="write", iostat=ios)

    if (ios /= 0) then
        print *, "ERROR: Could not create test file."
        stop 1
    end if

    call system_clock(count=start_tick, count_rate=tick_rate)

    ! Sequential write benchmark.
    do j = 1, blocks
        write(unit, iostat=ios) buffer
        if (ios /= 0) then
            print *, "ERROR: Write failed."
            close(unit, status="delete")
            stop 1
        end if
    end do

    close(unit)

    call system_clock(count=end_tick)

    write_seconds = real(end_tick - start_tick, real64) / &
                    real(tick_rate, real64)

    ! Ask the operating system to flush pending writes.
    call execute_command_line("sync -f " // trim(filename), &
                              exitstat=ios)

    if (ios /= 0) then
        print *, "WARNING: Could not confirm storage flush."
    end if

    ! Reopen the file for sequential reading.
    open(newunit=unit, file=trim(filename), status="old", &
         access="stream", form="unformatted", &
         action="read", iostat=ios)

    if (ios /= 0) then
        print *, "ERROR: Could not reopen test file."
        stop 1
    end if

    checksum = 0
    call system_clock(count=start_tick)

    do j = 1, blocks
        read(unit, iostat=ios) buffer

        if (ios /= 0) then
            print *, "ERROR: Read failed."
            close(unit)
            stop 1
        end if

        do i = 1, block_size
            checksum = checksum + int(buffer(i), int64)
        end do
    end do

    close(unit)
    call system_clock(count=end_tick)

    read_seconds = real(end_tick - start_tick, real64) / &
                   real(tick_rate, real64)

    ! Calculate throughput.
    if (write_seconds > 0.0_real64) then
        write_mbps = real(block_size * blocks, real64) / &
                     (1024.0_real64 ** 2) / write_seconds
    else
        write_mbps = 0.0_real64
    end if

    if (read_seconds > 0.0_real64) then
        read_mbps = real(block_size * blocks, real64) / &
                    (1024.0_real64 ** 2) / read_seconds
    else
        read_mbps = 0.0_real64
    end if

    print *, "PCBench SATA Sequential Throughput"
    print *, "----------------------------------"
    print *, "Test size:      512 MiB"
    print *, "Block size:     4 MiB"
    print *, "Write speed:    ", write_mbps, " MiB/s"
    print *, "Read speed:     ", read_mbps, " MiB/s"
    print *, "Checksum:       ", checksum

    ! Remove the temporary test file.
    open(newunit=unit, file=trim(filename), status="old", &
         iostat=ios)

    if (ios == 0) close(unit, status="delete")

end program sata_throughput
