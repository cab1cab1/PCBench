
| cards devices stream line output |

jsonString := [ :value |
    | result |
    result := WriteStream on: String new.
    result nextPut: $".
    value do: [ :character |
        character asciiValue = 34
            ifTrue: [ result nextPutAll: '\"' ]
            ifFalse: [
                character asciiValue = 92
                    ifTrue: [ result nextPutAll: '\\' ]
                    ifFalse: [
                        character asciiValue = 10
                            ifTrue: [ result nextPutAll: '\n' ]
                            ifFalse: [
                                character asciiValue = 13
                                    ifTrue: [ result nextPutAll: '\r' ]
                                    ifFalse: [
                                        result nextPut: character
                                    ]
                            ]
                    ]
            ]
    ].
    result nextPut: $".
    result contents
].

cards := '/proc/asound/cards'.
devices := OrderedCollection new.

(FileStream fileExists: cards)
    ifTrue: [
        stream := FileStream open: cards mode: FileStream read.
        [
            [stream atEnd]
                whileFalse: [
                    line := stream nextLine.
                    (line findString: '[') > 0
                        ifTrue: [
                            devices add: line withBlanksTrimmed
                        ].
                ].
        ] ensure: [ stream close ].
    ].

output := WriteStream on: String new.

output nextPutAll: '{'.
output nextPutAll: '"benchmark":"motherboard_audio_inventory",'.
output nextPutAll: '"language":"Smalltalk",'.
output nextPutAll: '"platform":"Linux",'.
output nextPutAll: '"available":'.
output nextPutAll: (FileStream fileExists: cards) printString.
output nextPutAll: ','.
output nextPutAll: '"audio_controller_count":'.
output nextPutAll: devices size printString.
output nextPutAll: ','.
output nextPutAll: '"controllers":['.

devices do: [ :device |
    output nextPutAll: (jsonString value: device).
    device ~= devices last
        ifTrue: [ output nextPut: $, ].
].

output nextPutAll: ']}'.

Transcript show: output contents; nl.
