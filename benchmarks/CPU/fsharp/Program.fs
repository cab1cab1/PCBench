open System
open System.Diagnostics
open System.Text.Json

let iterations = 5_000_000

let benchmark () =
    let stopwatch = Stopwatch.StartNew()

    let result =
        [| 1 .. iterations |]
        |> Array.filter (fun x -> x % 2 = 0)
        |> Array.map (fun x -> x * 3 + 7)
        |> Array.sum

    stopwatch.Stop()

    let durationMs = stopwatch.ElapsedMilliseconds

    let score =
        if durationMs > 0L then
            float iterations / stopwatch.Elapsed.TotalSeconds
        else
            0.0

    {| 
        benchmark = "F# Functional Collection Processing"
        category = "CPU"
        language = "F#"
        score = score
        unit = "input-elements/sec"
        duration_ms = durationMs
        result = result
        success = true
    |}

[<EntryPoint>]
let main _ =
    let result = benchmark ()

    let options = JsonSerializerOptions(WriteIndented = false)
    let json = JsonSerializer.Serialize(result, options)

    printfn "%s" json

    0