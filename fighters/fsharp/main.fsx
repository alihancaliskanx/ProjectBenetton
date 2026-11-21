open System

let dirs = [| "N"; "E"; "S"; "W"; "NE"; "SE"; "SW"; "NW" |]
let dx = [| 0; 1; 0; -1; 1; 1; -1; -1 |]
let dy = [| -1; 0; 1; 0; -1; 1; 1; -1 |]

let rec loop heading tx ty lastRetarget =
    match Console.ReadLine() with
    | null -> ()
    | line ->
        let parts = line.Split([| ' '; '\t' |], StringSplitOptions.RemoveEmptyEntries)
        if parts.Length < 11 then
            Console.WriteLine("STAY")
            Console.Out.Flush()
            loop heading tx ty lastRetarget
        else
            let tick = int parts.[1]
            let x = int parts.[2]
            let y = int parts.[3]
            let w = int parts.[4]
            let h = int parts.[5]
            let seed = int parts.[10]
            let energy = if parts.Length >= 12 then int parts.[11] else 0
            let nb =
                [| for i in 0..7 do
                    if i < 4 then int parts.[6 + i]
                    elif parts.Length >= 16 then int parts.[12 + (i - 4)]
                    else 3 |]

            let mx = max 3 (w / 5)
            let my = max 3 (h / 5)
            let tx', ty', lr' =
                if tx < 0 || tick - lastRetarget >= 30 || abs (x - tx) + abs (y - ty) <= 3 then
                    let ntx = mx + ((seed * 37 + tick * 31) % max 1 (w - 2 * mx))
                    let nty = my + ((seed * 83 + tick * 17) % max 1 (h - 2 * my))
                    ntx, nty, tick
                else
                    tx, ty, lastRetarget

            let openCard = [0..3] |> List.filter (fun i -> nb.[i] = 0 || nb.[i] = 2) |> List.length
            if energy >= 8 && openCard >= 2 then
                Console.WriteLine("BURST")
                Console.Out.Flush()
                loop heading tx' ty' lr'
            else
                let nearEdge = x <= 2 || x >= w - 3 || y <= 2 || y >= h - 3
                let curDist = abs (tx' - x) + abs (ty' - y)
                let scoreDir d =
                    let nx = x + dx.[d]
                    let ny = y + dy.[d]
                    let cellScore = match nb.[d] with | 2 -> 64 | 0 -> 46 | _ -> 6
                    let prog = (curDist - (abs (tx' - nx) + abs (ty' - ny))) * (if nearEdge then 44 else 25)
                    let edgePen = if nx <= 2 || nx >= w - 3 || ny <= 2 || ny >= h - 3 then -55 else 0
                    let mom = if d = heading then 10 else 0
                    let rot = if d = ((heading + 1) % 8) then 6 else 0
                    cellScore + prog + edgePen + mom + rot + ((seed + d * 17) % 7)

                let valid =
                    [0..7]
                    |> List.filter (fun d ->
                        nb.[d] <> 3 && x + dx.[d] >= 0 && y + dy.[d] >= 0 && x + dx.[d] < w && y + dy.[d] < h)

                match valid with
                | [] ->
                    Console.WriteLine("STAY")
                    Console.Out.Flush()
                    loop heading tx' ty' lr'
                | ds ->
                    let bestD = ds |> List.maxBy scoreDir
                    let cmd =
                        if energy >= 4 && (nb.[bestD] = 2 || nearEdge) then "DASH " + dirs.[bestD]
                        else dirs.[bestD]
                    Console.WriteLine(cmd)
                    Console.Out.Flush()
                    loop bestD tx' ty' lr'

loop 0 -1 -1 -100
exit 0
