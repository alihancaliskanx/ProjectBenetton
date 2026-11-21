io.stdout:setvbuf("line")

local DIRS = {"N", "E", "S", "W", "NE", "SE", "SW", "NW"}
local DX   = {0, 1, 0, -1, 1, 1, -1, -1}
local DY   = {-1, 0, 1, 0, -1, 1, 1, -1}

local heading = 5
local tx, ty = -1, -1
local last_retarget = -100

for line in io.lines() do
    local p = {}
    for tok in line:gmatch("%S+") do
        p[#p + 1] = tok
    end
    if #p < 11 then
        io.write("STAY\n")
        io.flush()
    else
        local tick   = tonumber(p[2]) or 0
        local x      = tonumber(p[3]) or 0
        local y      = tonumber(p[4]) or 0
        local w      = tonumber(p[5]) or 96
        local h      = tonumber(p[6]) or 64
        local nb     = {
            tonumber(p[7]) or 3, tonumber(p[8]) or 3, tonumber(p[9]) or 3, tonumber(p[10]) or 3,
            tonumber(p[13]) or 3, tonumber(p[14]) or 3, tonumber(p[15]) or 3, tonumber(p[16]) or 3,
        }
        local seed   = tonumber(p[11]) or 0
        local energy = tonumber(p[12]) or 0

        local mx = math.max(3, math.floor(w / 5))
        local my = math.max(3, math.floor(h / 5))
        if tx < 0 or (tick - last_retarget) >= 24 or (math.abs(x - tx) + math.abs(y - ty)) <= 3 then
            tx = mx + ((seed * 37 + tick * 23) % math.max(1, w - 2 * mx))
            ty = my + ((seed * 61 + tick * 17) % math.max(1, h - 2 * my))
            last_retarget = tick
        end

        local open_card = 0
        for i = 1, 4 do
            if nb[i] == 0 or nb[i] == 2 then open_card = open_card + 1 end
        end

        if energy >= 8 and open_card >= 2 then
            io.write("BURST\n")
            io.flush()
        else
            local near_edge = (x <= 2 or x >= w - 3 or y <= 2 or y >= h - 3)
            local cur_dist  = math.abs(tx - x) + math.abs(ty - y)
            local best_d    = nil
            local best_sc   = -1000000

            for d = 1, 8 do
                if nb[d] ~= 3 then
                    local nx = x + DX[d]
                    local ny = y + DY[d]
                    if nx >= 0 and ny >= 0 and nx < w and ny < h then
                        local sc = (nb[d] == 2 and 66) or (nb[d] == 0 and 46) or 6
                        local prog = cur_dist - (math.abs(tx - nx) + math.abs(ty - ny))
                        sc = sc + prog * (near_edge and 44 or 25)
                        if nx <= 2 or nx >= w - 3 or ny <= 2 or ny >= h - 3 then
                            sc = sc - 55
                        end
                        if d == heading then sc = sc + 12 end
                        sc = sc + ((seed + d * 13) % 7)
                        if sc > best_sc then
                            best_sc = sc
                            best_d  = d
                        end
                    end
                end
            end

            if best_d then
                heading = best_d
                if energy >= 4 and (nb[best_d] == 2 or near_edge) then
                    io.write("DASH " .. DIRS[best_d] .. "\n")
                else
                    io.write(DIRS[best_d] .. "\n")
                end
            else
                io.write("STAY\n")
            end
            io.flush()
        end
    end
end
