open System

let dirs = [| "N"; "NE"; "E"; "SE"; "S"; "SW"; "W"; "NW" |]
let protoIdx = [| 0; 4; 1; 5; 2; 6; 3; 7 |]
let rng = Random.Shared

let rec pickWeighted (weights: int[]) idx rem =
    if idx >= weights.Length - 1 || rem < weights.[idx] then idx
    else pickWeighted weights (idx + 1) (rem - weights.[idx])

let rec loop heading =
    match Console.ReadLine() with
    | null -> ()
    | line ->
        let parts = line.Split([| ' '; '\t' |], StringSplitOptions.RemoveEmptyEntries)
        if parts.Length < 11 then
            Console.WriteLine("STAY")
            Console.Out.Flush()
            loop heading
        else
            let raw =
                [| for i in 0..7 do
                    if i < 4 then int parts.[6 + i]
                    elif parts.Length >= 16 then int parts.[12 + (i - 4)]
                    else 3 |]
            let energy = if parts.Length >= 12 then int parts.[11] else 0
            let openCard = [0..3] |> List.filter (fun i -> raw.[i] = 0 || raw.[i] = 2) |> List.length

            if energy >= 8 && openCard >= 2 && rng.Next(100) < 42 then
                Console.WriteLine("BURST")
                Console.Out.Flush()
                loop heading
            else
                let weights =
                    [| for d in 0..7 do
                        let cell = raw.[protoIdx.[d]]
                        if cell = 3 then 0
                        else
                            let baseWt = match cell with | 2 -> 32 | 0 -> 24 | _ -> 9
                            let diff = (d - heading + 8) % 8
                            let mom = if diff = 0 then 30 elif diff = 1 || diff = 7 then 15 else 0
                            baseWt + mom |]
                let total = Array.sum weights
                if total <= 0 then
                    Console.WriteLine("STAY")
                    Console.Out.Flush()
                    loop heading
                else
                    let chosen = pickWeighted weights 0 (rng.Next(total))
                    let cell = raw.[protoIdx.[chosen]]
                    let cmd =
                        if energy >= 4 && ((cell = 2 && rng.Next(100) < 50) || rng.Next(100) < 22) then
                            "DASH " + dirs.[chosen]
                        else
                            dirs.[chosen]
                    Console.WriteLine(cmd)
                    Console.Out.Flush()
                    loop chosen

loop (rng.Next(8))
exit 0
