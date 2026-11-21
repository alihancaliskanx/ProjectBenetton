open System

// Octagon Spinner: rotates smoothly through all 8 compass headings carving rings and loops
let dirs = [| "N"; "NE"; "E"; "SE"; "S"; "SW"; "W"; "NW" |]
let protoIdx = [| 0; 4; 1; 5; 2; 6; 3; 7 |]
let rng = Random.Shared

let rec loop heading spin stepsLeft =
    match Console.ReadLine() with
    | null -> ()
    | line ->
        let parts = line.Split([| ' '; '\t' |], StringSplitOptions.RemoveEmptyEntries)
        if parts.Length < 11 then
            Console.WriteLine("STAY")
            Console.Out.Flush()
            loop heading spin stepsLeft
        else
            let raw =
                [| for i in 0..7 do
                    if i < 4 then int parts.[6 + i]
                    elif parts.Length >= 16 then int parts.[12 + (i - 4)]
                    else 3 |]
            let energy = if parts.Length >= 12 then int parts.[11] else 0

            let heading', spin', stepsLeft' =
                if stepsLeft <= 0 || raw.[protoIdx.[heading]] = 3 then
                    let newSpin = if rng.Next(100) < 15 then -spin else spin
                    let mutable cand = (heading + newSpin + 8) % 8
                    let mutable tries = 0
                    while raw.[protoIdx.[cand]] = 3 && tries < 8 do
                        cand <- (cand + newSpin + 8) % 8
                        tries <- tries + 1
                    cand, newSpin, 2 + rng.Next(2)
                else
                    heading, spin, stepsLeft - 1

            let cmd =
                if energy >= 8 && rng.Next(100) < 35 then "BURST"
                else dirs.[heading']
            Console.WriteLine(cmd)
            Console.Out.Flush()
            loop heading' spin' stepsLeft'

loop (rng.Next(8)) (if rng.Next(2) = 0 then 1 else -1) 2
exit 0
