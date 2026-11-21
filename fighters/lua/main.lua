io.stdout:setvbuf("line")
math.randomseed(os.time() + math.floor(os.clock() * 1e6))
math.random(); math.random()

local DIRS      = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"}
local PROTO_IDX = {1, 5, 2, 6, 3, 7, 4, 8}

local heading = math.random(1, 8)

for line in io.lines() do
    local p = {}
    for tok in line:gmatch("%S+") do
        p[#p + 1] = tok
    end
    if #p < 11 then
        io.write("STAY\n")
        io.flush()
    else
        local raw = {
            tonumber(p[7]) or 3, tonumber(p[8]) or 3, tonumber(p[9]) or 3, tonumber(p[10]) or 3,
            tonumber(p[13]) or 3, tonumber(p[14]) or 3, tonumber(p[15]) or 3, tonumber(p[16]) or 3,
        }
        local energy = tonumber(p[12]) or 0

        local open_card = 0
        for i = 1, 4 do
            if raw[i] == 0 or raw[i] == 2 then open_card = open_card + 1 end
        end

        if energy >= 8 and open_card >= 2 and math.random(100) <= 40 then
            io.write("BURST\n")
            io.flush()
        else
            local weights = {}
            local total = 0
            for d = 1, 8 do
                local cell = raw[PROTO_IDX[d]]
                if cell == 3 then
                    weights[d] = 0
                else
                    local wt = (cell == 2 and 32) or (cell == 0 and 24) or 9
                    local diff = (d - heading) % 8
                    if diff == 0 then wt = wt + 32
                    elseif diff == 1 or diff == 7 then wt = wt + 14 end
                    weights[d] = wt
                    total = total + wt
                end
            end

            if total <= 0 then
                io.write("STAY\n")
            else
                local pick = math.random(0, total - 1)
                local chosen = 1
                for d = 1, 8 do
                    if pick < weights[d] then
                        chosen = d
                        break
                    end
                    pick = pick - weights[d]
                end
                heading = chosen
                local cell = raw[PROTO_IDX[chosen]]
                if energy >= 4 and ((cell == 2 and math.random(100) <= 55) or math.random(100) <= 28) then
                    io.write("DASH " .. DIRS[chosen] .. "\n")
                else
                    io.write(DIRS[chosen] .. "\n")
                end
            end
            io.flush()
        end
    end
end
