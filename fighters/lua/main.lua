-- Speed Sprinter: hoards energy to 4 and chains constant DASH bursts across open lanes
io.stdout:setvbuf("line")

local DIRS      = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"}
local PROTO_IDX = {1, 5, 2, 6, 3, 7, 4, 8}

local seeded = false
local heading = 1

for line in io.lines() do
    local p = {}
    for tok in line:gmatch("%S+") do
        p[#p + 1] = tok
    end
    if #p < 11 then
        io.write("STAY\n")
        io.flush()
    else
        if not seeded then
            local s = tonumber(p[11]) or 0
            math.randomseed(os.time() + s * 7919 + math.floor(os.clock() * 1e6))
            math.random(); math.random()
            heading = math.random(1, 8)
            seeded = true
        end

        local raw = {
            tonumber(p[7]) or 3, tonumber(p[8]) or 3, tonumber(p[9]) or 3, tonumber(p[10]) or 3,
            tonumber(p[13]) or 3, tonumber(p[14]) or 3, tonumber(p[15]) or 3, tonumber(p[16]) or 3,
        }
        local energy = tonumber(p[12]) or 0

        if raw[PROTO_IDX[heading]] == 3 or math.random(100) <= 18 then
            local valid = {}
            for d = 1, 8 do
                if raw[PROTO_IDX[d]] ~= 3 then valid[#valid + 1] = d end
            end
            if #valid > 0 then
                heading = valid[math.random(1, #valid)]
            end
        end

        if energy >= 4 and raw[PROTO_IDX[heading]] ~= 3 then
            io.write("DASH " .. DIRS[heading] .. "\n")
        else
            io.write(DIRS[heading] .. "\n")
        end
        io.flush()
    end
end
