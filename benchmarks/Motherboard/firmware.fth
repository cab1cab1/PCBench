
\ PCBench - Motherboard Firmware Inventory
\ Language: Gforth
\ Platform: Linux

256 constant MAX-LINE
create line-buffer MAX-LINE allot

: json-quote ( addr len -- )
    ." """
    0 do
        dup i + c@ 
        case
            34 of ." \"" endof
            92 of ." \\" endof
            10 of ." \n" endof
            13 of ." \r" endof
            9  of ." \t" endof
            dup emit
        endcase
    loop
    drop
    ." """
;

: read-line-safe ( addr len -- )
    r/o open-file
    if
        drop
        2drop
        s" Unknown" json-quote
    else
        >r
        line-buffer MAX-LINE r@ read-line
        if
            drop
            drop
            r> close-file drop
            s" Unknown" json-quote
        else
            if
                line-buffer swap json-quote
            else
                drop
                s" Unknown" json-quote
            then
            r> close-file drop
        then
    then
;

: firmware-info ( -- )
    ." {"
    cr
    ." ""benchmark"": ""motherboard_firmware_inventory"","
    cr
    ." ""language"": ""Forth"","
    cr
    ." ""platform"": ""Linux"","
    cr

    ." ""bios_vendor"": "
    s" /sys/class/dmi/id/bios_vendor" read-line-safe
    ." ,"
    cr

    ." ""bios_version"": "
    s" /sys/class/dmi/id/bios_version" read-line-safe
    ." ,"
    cr

    ." ""bios_date"": "
    s" /sys/class/dmi/id/bios_date" read-line-safe
    ." ,"
    cr

    ." ""board_vendor"": "
    s" /sys/class/dmi/id/board_vendor" read-line-safe
    ." ,"
    cr

    ." ""board_name"": "
    s" /sys/class/dmi/id/board_name" read-line-safe
    cr

    ." }"
    cr
;

firmware-info
bye
