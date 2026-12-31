-- Luciart by ekiy : paint tags on the walls, they stay on the map.
-- Facing a wall, on foot: T paints, hold T erases, H changes the tag.
-- Pad: RB + right paints (hold: erases), RB + left changes the tag.
local VERSION = "1.0.1"
local KEY_PAINT, KEY_NEXT = "T", "H"
local PAD_WITH, PAD_PAINT, PAD_NEXT = "RB", "DPAD_RIGHT", "DPAD_LEFT"
local REACH = 2.2      -- how close to the wall, in metres
local PAINT_TIME = 4.5 -- seconds for one tag
local NEAR, FAR = 70, 90 -- tags are laid when nearer than NEAR, taken away beyond FAR
local BUDGET = 1850    -- marks laid at once: the game keeps about 2000 for everything
local MOST = 80        -- tags kept in the save

-- { what, word or shape, colour at the bottom, colour at the top }
local TAGS = {
	{ "EKIY", { "EKIY" }, { 1, 0.35, 0 }, { 1, 0, 0.55 } },
	{ "LUCIA", { "LUCIA" }, { 0.5, 0, 1 }, { 0, 0.85, 1 } },
	{ "JASON", { "JASON" }, { 0, 0.55, 0.1 }, { 0.75, 1, 0 } },
	{ "LUCIART", { "LUCIART" }, { 1, 0.1, 0 }, { 1, 0.85, 0 } },
	{ "BIKE LIFE", { "BIKE", "LIFE" }, { 0, 0.2, 1 }, { 0.2, 1, 0.9 } },
	{ "Crown", "crown", { 1, 0.5, 0 }, { 1, 0.9, 0 } },
	{ "Heart", "heart", { 0.7, 0, 0.1 }, { 1, 0.05, 0.35 } },
	{ "Smiley", "smiley", { 1, 0.65, 0 }, { 1, 0.95, 0 } },
}

-- Your pictures (folder luciart\images, then "ADD MY PICTURES.bat") come before the tags
do
	local ok, list = pcall(function() return require("luciart_images") end)
	if ok and type(list) == "table" then
		local at = 0
		for _, v in list do
			if type(v) == "table" and type(v[4]) == "string" then at += 1 table.insert(TAGS, at, { v[1], { image = v } }) end
		end
	end
end

local clock = 0
local function log(m) vise.log("[luciart] ".. string.gsub(tostring(m), "%z", "?")) end
local told = {}
local function call(name, sig, ...)
	local r = table.pack(pcall(vise.native.call, name, sig, ...))
	if not r[1] and not told[name] then told[name] = true log(name .. ": " .. tostring(r[2])) end
	return table.unpack(r, 1, r.n)
end
local function ask(kind, name, sig, ...)
	local ok, v = call(name, sig, ...)
	return if ok and type(v) == kind then v else nil
end
local function valid(h) return type(h) == "string" and vise.native.handle_valid(h) end
local function s32(v) return if v >= 2 ^ 31 then v - 2 ^ 32 else v end

---------------------------------------------------------------- drawing
-- Letters on a 1 by 1 square, as lines the can follows.
local function arc(cx, cy, rx, ry, a, b, n)
	local t = {}
	for i = 0, n do local q = math.rad(a + (b - a) * i / n) t[#t + 1] = { cx + rx * math.cos(q), cy + ry * math.sin(q) } end
	return t
end
local function join(...)
	local t = {}
	for _, l in { ... } do for _, v in l do t[#t + 1] = v end end
	return t
end
local ABC = {
	A = { 0.72, { { 0, 0 }, { 0.36, 1 }, { 0.72, 0 } }, { { 0.13, 0.36 }, { 0.6, 0.36 } } },
	B = { 0.62, { { 0, 0 }, { 0, 1 } }, join({ { 0, 1 } }, arc(0.3, 0.76, 0.26, 0.24, 90, -90, 6), { { 0, 0.52 } }), join(arc(0.32, 0.26, 0.3, 0.26, 90, -90, 6), { { 0, 0 } }) },
	C = { 0.62, arc(0.36, 0.5, 0.36, 0.5, 50, 310, 10) },
	D = { 0.66, { { 0, 0 }, { 0, 1 } }, join({ { 0, 1 } }, arc(0.24, 0.5, 0.42, 0.5, 90, -90, 9), { { 0, 0 } }) },
	E = { 0.56, { { 0.56, 1 }, { 0, 1 }, { 0, 0 }, { 0.58, 0 } }, { { 0, 0.52 }, { 0.46, 0.54 } } },
	F = { 0.54, { { 0.56, 1 }, { 0, 1 }, { 0, 0 } }, { { 0, 0.52 }, { 0.46, 0.54 } } },
	G = { 0.68, join(arc(0.36, 0.5, 0.36, 0.5, 50, 330, 10), { { 0.68, 0.45 }, { 0.4, 0.45 } }) },
	H = { 0.62, { { 0, 0 }, { 0, 1 } }, { { 0.62, 0 }, { 0.62, 1 } }, { { 0, 0.5 }, { 0.62, 0.54 } } },
	I = { 0.12, { { 0.06, 0 }, { 0.06, 1 } } },
	J = { 0.52, join({ { 0.52, 1 }, { 0.52, 0.3 } }, arc(0.26, 0.28, 0.26, 0.28, 0, -170, 7)) },
	K = { 0.62, { { 0, 0 }, { 0, 1 } }, { { 0.6, 1 }, { 0.03, 0.46 }, { 0.64, 0 } } },
	L = { 0.54, { { 0, 1 }, { 0, 0 }, { 0.56, 0 } } },
	M = { 0.82, { { 0, 0 }, { 0.06, 1 }, { 0.41, 0.35 }, { 0.76, 1 }, { 0.82, 0 } } },
	N = { 0.64, { { 0, 0 }, { 0, 1 }, { 0.64, 0 }, { 0.64, 1 } } },
	O = { 0.74, arc(0.37, 0.5, 0.37, 0.5, 90, 450, 14) },
	P = { 0.6, { { 0, 0 }, { 0, 1 } }, join({ { 0, 1 } }, arc(0.3, 0.73, 0.3, 0.27, 90, -90, 6), { { 0, 0.46 } }) },
	Q = { 0.76, arc(0.37, 0.5, 0.37, 0.5, 90, 450, 14), { { 0.46, 0.28 }, { 0.78, -0.06 } } },
	R = { 0.64, { { 0, 0 }, { 0, 1 } }, join({ { 0, 1 } }, arc(0.3, 0.75, 0.3, 0.25, 90, -90, 6), { { 0, 0.5 } }), { { 0.24, 0.5 }, { 0.66, 0 } } },
	S = { 0.6, join(arc(0.31, 0.75, 0.28, 0.25, 35, 250, 7), arc(0.29, 0.25, 0.3, 0.27, 75, -145, 7)) },
	T = { 0.66, { { 0, 1 }, { 0.66, 1 } }, { { 0.33, 1 }, { 0.33, 0 } } },
	U = { 0.62, join({ { 0, 1 }, { 0, 0.32 } }, arc(0.31, 0.32, 0.31, 0.32, 180, 360, 8), { { 0.62, 1 } }) },
	V = { 0.7, { { 0, 1 }, { 0.35, 0 }, { 0.7, 1 } } },
	W = { 0.9, { { 0, 1 }, { 0.2, 0 }, { 0.45, 0.65 }, { 0.7, 0 }, { 0.9, 1 } } },
	X = { 0.66, { { 0, 0 }, { 0.66, 1 } }, { { 0, 1 }, { 0.66, 0 } } },
	Y = { 0.68, { { 0, 1 }, { 0.34, 0.48 }, { 0.68, 1 } }, { { 0.34, 0.48 }, { 0.34, 0 } } },
	Z = { 0.64, { { 0, 1 }, { 0.64, 1 }, { 0, 0 }, { 0.66, 0 } } },
}

-- A tag as marks: { right, up, length, thickness, angle, r, g, b }, in metres from its middle.
local made = {}
local function drawing(k)
	if made[k] then return made[k] end
	local def = TAGS[k]
	if type(def[2]) == "table" and def[2].image then
		local _, w, h, code = table.unpack(def[2].image)
		local size = math.min(2.4 / w, 1.8 / h)
		local out = {}
		if def[2].image[5] == 1 then -- strokes: middle, length, thickness, angle, colour
			for i = 1, #code - 15, 16 do
				local a, b = tonumber(string.sub(code, i, i + 7), 16), tonumber(string.sub(code, i + 8, i + 15), 16)
				out[#out + 1] = {
					((a // 16777216) - w / 2) * size, (h / 2 - (a // 65536) % 256) * size, ((a // 256) % 256) * size, (a % 256) * size, -math.rad(b // 16777216),
					((b // 65536) % 256) / 255, ((b // 256) % 256) / 255, (b % 256) / 255,
				}
			end
			made[k] = { list = out, w = w * size, h = h * size, time = math.clamp(#out / 110, 5, 12) }
			return made[k]
		end
		for i = 1, #code - 13, 14 do
			local function hex(a) return tonumber(string.sub(code, i + a, i + a + 1), 16) end
			local x, y, bw, bh2 = hex(0), hex(2), hex(4), hex(6)
			-- a hair wider than the box, so no wall shows between two of them
			out[#out + 1] = { (x + bw / 2 - w / 2) * size, (h / 2 - y - bh2 / 2) * size, bw * size + 0.004, bh2 * size + 0.004, 0, hex(8) / 255, hex(10) / 255, hex(12) / 255 }
		end
		made[k] = { list = out, w = w * size, h = h * size, time = math.clamp(#out / 110, 5, 12) }
		return made[k]
	end
	local lines, W, H, thick = {}, 0, 0, 0.1
	if type(def[2]) == "table" then
		local rows, tall = def[2], if #def[2] > 1 then 0.62 else 0.85
		for _, word in rows do -- a long word is painted smaller
			local units = -0.27
			for i = 1, #word do units += ABC[string.sub(word, i, i)][1] + 0.27 end
			tall = math.min(tall, 2.7 / units)
		end
		H = #rows * tall + (#rows - 1) * 0.24
		thick = tall * 0.135
		for r, word in rows do
			local wide = 0
			for i = 1, #word do wide += ABC[string.sub(word, i, i)][1] * tall + tall * 0.27 end
			wide -= tall * 0.27
			W = math.max(W, wide)
			local x, y = -wide / 2, H / 2 - r * tall - (r - 1) * 0.24
			for i = 1, #word do
				local c = ABC[string.sub(word, i, i)]
				local hop = if i % 2 == 0 then 0.05 * tall else -0.03 * tall -- the letters dance a little
				local grow = if i == 1 or i == #word then 1.1 else 1
				for j = 2, #c do
					local t = {}
					for _, v in c[j] do t[#t + 1] = { x + v[1] * tall + (v[2] - 0.5) * 0.16 * tall, y + v[2] * tall * grow + hop } end
					lines[#lines + 1] = t
				end
				x += c[1] * tall + tall * 0.27
			end
		end
	else
		W, H = 1.2, 1.1
		if def[2] == "crown" then
			lines = { { { -0.5, -0.35 }, { -0.62, 0.35 }, { -0.28, 0.02 }, { 0, 0.5 }, { 0.28, 0.02 }, { 0.62, 0.35 }, { 0.5, -0.35 }, { -0.5, -0.35 } }, { { -0.46, -0.17 }, { 0.46, -0.17 } } }
		elseif def[2] == "heart" then
			local t = {}
			for i = 0, 26 do
				local q = math.rad(180 + i * 360 / 26)
				t[#t + 1] = { 0.036 * 16 * math.sin(q) ^ 3, 0.036 * (13 * math.cos(q) - 5 * math.cos(2 * q) - 2 * math.cos(3 * q) - math.cos(4 * q)) }
			end
			lines = { t }
		else
			lines = { arc(0, 0, 0.52, 0.52, 90, 450, 22), arc(0, 0.02, 0.29, 0.3, 200, 340, 8), { { -0.18, 0.12 }, { -0.18, 0.24 } }, { { 0.18, 0.12 }, { 0.18, 0.24 } } }
		end
	end
	local seed = k * 77 + 5
	local function rnd(a, b) seed = (seed * 16807) % 2147483647 return a + (b - a) * seed / 2147483647 end
	for _ = 1, 5 do rnd(0, 1) end
	-- paint that runs
	local drips = {}
	for _ = 1, 4 do
		local l = lines[math.floor(rnd(1, #lines + 0.999))]
		local v = l[math.floor(rnd(1, #l + 0.999))]
		if v[2] < 0.1 then drips[#drips + 1] = { v, { v[1], v[2] - rnd(0.16, 0.42) } } end
	end
	local out = {}
	local function stroke(l, wd, piece, pick, dx, dy)
		local function dot(x, y, an, all)
			local c = pick(y)
			for r = 0, if all then 2 else 0 do out[#out + 1] = { x, y, wd * 0.86, wd * 0.86, an + r * math.pi / 6, c[1], c[2], c[3] } end
		end
		local was = nil
		for i = 2, #l do
			local x1, y1, x2, y2 = l[i - 1][1] + dx, l[i - 1][2] + dy, l[i][1] + dx, l[i][2] + dy
			local L = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
			if L > 0.001 then
				local an = math.atan2(y2 - y1, x2 - x1)
				if was == nil then dot(x1, y1, an, true) else
					local turn = math.abs((an - was + math.pi) % (2 * math.pi) - math.pi)
					dot(x1, y1, (an + was) / 2, turn > 0.7)
				end
				local cnt = math.ceil(L / piece)
				for j = 1, cnt do
					local e = (j - 0.5) / cnt
					local x, y = x1 + (x2 - x1) * e, y1 + (y2 - y1) * e
					local c = pick(y)
					out[#out + 1] = { x, y, L / cnt + 0.012, wd, an, c[1], c[2], c[3] }
				end
				was = an
				if i == #l then dot(x2, y2, an, true) end
			end
		end
	end
	local function black() return { 0.01, 0.01, 0.015 } end
	local function fill(y)
		local t = math.clamp(y / H + 0.5, 0, 1)
		return { def[3][1] + (def[4][1] - def[3][1]) * t, def[3][2] + (def[4][2] - def[3][2]) * t, def[3][3] + (def[4][3] - def[3][3]) * t }
	end
	local function white() return { 1, 1, 1 } end
	for _, l in lines do stroke(l, thick * 1.75, 0.5, black, 0.012, -0.014) end
	for _, l in drips do stroke(l, 0.03, 0.5, fill, 0, 0) end
	for _, l in lines do stroke(l, thick, 0.07, fill, 0, 0) end
	for _, l in lines do stroke(l, thick * 0.16, 0.5, white, -thick * 0.2, thick * 0.2) end
	made[k] = { list = out, w = W, h = H }
	return made[k]
end

---------------------------------------------------------------- walls
local bh, ba, bn, bw = buffer.create(16), buffer.create(32), buffer.create(32), buffer.create(16)
local function ray(p, a, b)
	local id = ask("number", "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a[1], a[2], a[3], b[1], b[2], b[3], 1, p, 4)
	if id == nil or id == 0 then return nil end
	buffer.fill(bh, 0, 0)
	if ask("number", "SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, bh, ba, bn, bw, 0) ~= 2 or buffer.readu8(bh, 0) == 0 then return nil end
	return { buffer.readf32(ba, 0), buffer.readf32(ba, 4), buffer.readf32(ba, 8) }, { buffer.readf32(bn, 0), buffer.readf32(bn, 4), buffer.readf32(bn, 8) }
end
local function wall_ahead(p, x, y, z, h)
	local at, nv = ray(p, { x, y, z + 0.4 }, { x - math.sin(h) * REACH, y + math.cos(h) * REACH, z + 0.4 })
	if at == nil or math.abs(nv[3]) > 0.15 then return nil end
	local L = math.sqrt(nv[1] ^ 2 + nv[2] ^ 2)
	return { at[1], at[2], at[3], nv[1] / L, nv[2] / L }
end

---------------------------------------------------------------- tags on the map
local MARK = s32(vise.joaat("generic_footprint"))
local tags = {}      -- { x, y, z, nx, ny, name, cut }
local laid = {}      -- tag -> { ids, at }
local total = 0
local ok_s, saved = pcall(vise.storage.get, "tags")
if ok_s and type(saved) == "table" then for _, t in saved do if type(t) == "table" and type(t.x) == "number" then table.insert(tags, t) end end end
local pick = 1
do local ok, v = pcall(vise.storage.get, "pick") if ok then for i, tag in TAGS do if tag[1] == v then pick = i break end end end end
local function save() local ok, why = pcall(vise.storage.set, "tags", tags) if not ok then log("save: " .. tostring(why)) end end
local function index_of(name) for i, t in TAGS do if t[1] == name then return i end end return nil end
local function point(t, o, up, off) return t.x - t.ny * o + t.nx * off, t.y + t.nx * o + t.ny * off, t.z + up end
local function lay(t, c)
	local x, y, z = point(t, c[1], c[2], 0.03)
	local cs, sn = math.cos(c[5]), math.sin(c[5])
	local id = ask("number", "GRAPHICS::ADD_DECAL", "i32,v3,v3,v3,f32,f32,f32,f32,f32,f32,f32,f32,b,b,b,b->i32", MARK, x, y, z, -t.nx, -t.ny, 0.0,
		-t.ny * cs, t.nx * cs, sn, c[3], c[4], 0.2, c[6], c[7], c[8], 1.0, -1.0, true, false, false, false)
	return if id ~= 0 then id else nil
end
local function take_away(t)
	local l = laid[t]
	if l == nil then return end
	for _, id in l.ids do call("GRAPHICS::REMOVE_DECAL", "i32->", id) end
	total -= #l.ids
	laid[t] = nil
end
-- Lays the next marks of a tag; true once it is whole.
local function lay_some(t, n)
	local k = index_of(t.name)
	if k == nil then return true end
	local d = drawing(k)
	local l = laid[t]
	if l == nil then l = { ids = {}, at = 0, since = clock } laid[t] = l end
	local last = math.min(#d.list, t.cut or #d.list)
	for _ = 1, n do
		if l.at >= last then break end
		l.at += 1
		local id = lay(t, d.list[l.at])
		if id then table.insert(l.ids, id) total += 1 end
	end
	return l.at >= last
end
local function far(t, x, y, z) return math.sqrt((t.x - x) ^ 2 + (t.y - y) ^ 2 + (t.z - z) ^ 2) end
local look = 0
local function keep_up(x, y, z, busy)
	if clock < look then return end
	local todo, best = nil, NEAR
	for _, t in tags do
		if t ~= busy then
			local d, l = far(t, x, y, z), laid[t]
			if l and d > FAR then take_away(t) l = nil end
			if (l == nil or not l.whole) and d < best and index_of(t.name) then todo, best = t, d end
		end
	end
	if todo == nil then
		look = clock + 0.5
		-- the game drops marks when it needs room: a tag that lost many is laid again
		for t, l in laid do
			if t ~= busy and l.whole and clock > l.check and #l.ids > 0 then
				l.check = clock + 6
				local d = drawing(index_of(t.name))
				local seen = ask("number", "GRAPHICS::_GET_CURRENT_NUMBER_OF_TYPED_DECALS_IN_RANGE", "u32,v3,f32->u32", MARK % 2 ^ 32, t.x, t.y, t.z, math.max(d.w, d.h) * 0.75)
				if seen and seen < #l.ids * 0.6 then take_away(t) look = 0 return end
			end
		end
		return
	end
	if laid[todo] == nil and total + #drawing(index_of(todo.name)).list > BUDGET then
		local worst, w = nil, best + 5
		for t in laid do local d = far(t, x, y, z) if t ~= busy and d > w then worst, w = t, d end end
		if worst == nil then look = clock + 1 return end
		take_away(worst)
	end
	if lay_some(todo, 30) then laid[todo].whole, laid[todo].check = true, clock + 4 end
end

---------------------------------------------------------------- the can, in the hand
local CAN = vise.mm3_64("prop_am_spraypaint_01a")
local can = { ent = nil, spot = nil }
local function can_get(p, x, y, z)
	if valid(can.ent) then return can.ent end
	can.ent = nil
	if can.spot then
		for _, mission in { true, false } do
			local o = ask("string", "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", can.spot[1], can.spot[2], can.spot[3], 0.5, CAN, 0, mission)
			if valid(o) then
				can.ent, can.spot = o, nil
				call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o, false, false, false)
				call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o, false)
				return o
			end
		end
		if clock - can.spot[4] > 3 then can.spot = nil end
		return nil
	end
	call("STREAMING::REQUEST_MODEL", "u64->", CAN)
	if ask("boolean", "STREAMING::HAS_MODEL_LOADED", "u64->b", CAN) then
		local spot = { x, y, z + 20, clock }
		local ok, r = call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", CAN, spot[1], spot[2], spot[3], false)
		if ok and r ~= 0 then can.spot = spot end
	end
	return nil
end
local function can_show(p)
	if not valid(can.ent) then return end
	if can.held ~= p then
		local bone = ask("number", "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", p, vise.joaat("SKEL_R_Hand"))
		if bone and bone >= 0 then
			call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", can.ent, p, bone, 0.09, 0.02, -0.03, math.rad(-90), 0.0, 0.0, false, false, false, false, 2)
			call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", can.ent, true)
			can.held = p
		end
	end
end
-- out of the hand and out of the world: hiding it was not enough, it could stay in the hand
local function can_delete(o)
	if not valid(o) then return end
	call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o, false)
	call("ENTITY::DETACH_ENTITY", "h,b,b->", o, false, false)
	call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(o))
end
local function can_drop()
	can_delete(can.ent)
	can.ent, can.held = nil, nil
end
-- a can still held while nobody paints (left by a stopped script or an older version)
local function can_sweep(p, x, y, z)
	for _, mission in { true, false } do
		local o = ask("string", "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, 2.0, CAN, 0, mission)
		if valid(o) and ask("boolean", "ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", o, p) then can_delete(o) end
	end
end

---------------------------------------------------------------- painting
local job, note, note_at = nil, nil, 0
local shown = nil
local function say(m, time) note, note_at = m, clock + (time or 2.5) end
local function reach_to(p, x, y, z, h, wx, wy, wz)
	local dx, dy = wx - x, wy - y
	local r, f, u = dx * math.cos(h) + dy * math.sin(h), -dx * math.sin(h) + dy * math.cos(h), wz - z
	-- the hand stays a little before the wall, and within reach
	f = math.clamp(f - 0.22, 0.25, 0.6)
	r, u = math.clamp(r, -0.35, 0.6), math.clamp(u, -0.35, 0.85)
	call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", p, 4, p, 0, r, f, u, 0, 150, 250)
end
local function start(p, x, y, z, wall)
	local d = drawing(pick)
	local t = { x = wall[1], y = wall[2], z = z + 0.45, nx = wall[4], ny = wall[5], name = TAGS[pick][1] }
	while total + #d.list > BUDGET do
		local worst, w = nil, 0
		for o in laid do local q = far(o, x, y, z) if q > w then worst, w = o, q end end
		if worst == nil then break end
		take_away(worst)
	end
	table.insert(tags, t)
	while #tags > MOST do take_away(tags[1]) table.remove(tags, 1) end
	job = { t = t, n = 0, at = 0, x = x, y = y, count = #d.list, hiss = 0 }
	call("ENTITY::SET_ENTITY_HEADING", "h,f32->", p, math.atan2(t.nx, -t.ny))
	pcall(vise.audio.play_at, "luciart/shake.wav", x, y, z, { volume = 0.8, near = 3, far = 25 })
end
local function finish(p, whole)
	local t = job.t
	if laid[t] then
		if not whole then t.cut = laid[t].at end
		laid[t].whole, laid[t].check = true, clock + 6
	end
	if not whole and (t.cut or 0) < 20 then
		take_away(t)
		local i = table.find(tags, t)
		if i then table.remove(tags, i) end
	end
	if job.sound then pcall(vise.audio.stop, job.sound) end
	job = nil
	can_drop()
	save()
end
local function paint(p, x, y, z, h, dt)
	job.at += dt
	local d = drawing(index_of(job.t.name))
	if math.sqrt((x - job.x) ^ 2 + (y - job.y) ^ 2) > 0.9 then finish(p, false) return end
	can_get(p, x, y, z)
	can_show(p)
	local go = math.max(0, job.at - 0.9) -- the can is shaken first
	local want = math.min(job.count, math.floor(job.count * go / (d.time or PAINT_TIME)))
	local c = d.list[math.clamp(want, 1, job.count)]
	local wx, wy, wz = point(job.t, c[1], c[2], 0)
	if go == 0 then wx, wy, wz = x - math.sin(h) * 0.5, y + math.cos(h) * 0.5, z + 0.25 + math.sin(clock * 38) * 0.05 end
	reach_to(p, x, y, z, h, wx, wy, wz)
	if go > 0 and clock > job.hiss then
		job.hiss = clock + 0.8
		local ok, id = pcall(vise.audio.play_at, "luciart/spray.wav", wx, wy, wz, { volume = 0.5, near = 3, far = 25 })
		job.sound = if ok then id else nil
	end
	if want > job.n then
		local whole = lay_some(job.t, math.min(want - job.n, 30))
		job.n = laid[job.t].at
		if whole then finish(p, true) end
	end
end
local function erase(x, y, z)
	local best, w = nil, 3.5
	for _, t in tags do local d = far(t, x, y, z) if d < w then best, w = t, d end end
	if best == nil then say("No tag here") return end
	take_away(best)
	table.remove(tags, table.find(tags, best))
	save()
	say("Tag erased")
end

---------------------------------------------------------------- keys
local held = {}
local function fresh(name, now) local was = held[name] held[name] = now return now and not was end
local function key(name) local ok, d = pcall(vise.input.is_down, name) return ok and d == true end
local function pad(name) local ok, d = pcall(vise.input.pad_is_down, name) return ok and d == true end
local since, used, seen_wall, next_look = nil, false, nil, 0
local next_sweep = 0
local still = nil
local test = nil -- set by the test script through the storage

vise.on_tick(function(dt)
	dt = math.clamp(dt, 0.001, 0.1)
	clock += dt
	if clock < 1 then return end
	local p = ask("string", "PLAYER::PLAYER_PED_ID", "->h")
	if not valid(p) then shown = nil return end
	local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true)
	if not ok or type(x) ~= "number" then return end
	local h = ask("number", "ENTITY::GET_ENTITY_HEADING", "h->f32", p) or 0
	keep_up(x, y, z, job and job.t)
	pcall(vise.audio.listener, x, y, z, h)
	if job then
		local fine, bad = pcall(paint, p, x, y, z, h, dt)
		if not fine then log("paint: " .. tostring(bad)) if job then finish(p, false) end end
		shown = nil
		return
	end
	if clock > next_sweep then next_sweep = clock + 2 can_sweep(p, x, y, z) end
	if ask("boolean", "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", p, true) then shown = nil since = nil return end
	if clock > next_look then next_look = clock + 0.15 seen_wall = wall_ahead(p, x, y, z, h) end
	-- the help shows for a few seconds when one stops at a wall
	if seen_wall and (ask("number", "ENTITY::GET_ENTITY_SPEED", "h->f32", p) or 0) < 0.3 then still = still or clock else still = nil end
	shown = if still and clock > still + 0.5 and clock < still + 7 then TAGS[pick][1] else nil
	if seen_wall then can_get(p, x, y, z) end
	if test == nil then local okt, v = pcall(vise.storage.get, "test") test = if okt and type(v) == "number" then v else 0 if test ~= 0 then pcall(vise.storage.set, "test", 0) end end
	if test < 0 and clock > 4 then test = 0 erase(x, y, z) end
	local both = pad(PAD_WITH)
	if fresh("next", key(KEY_NEXT) or (both and pad(PAD_NEXT))) and seen_wall then
		pick = pick % #TAGS + 1
		still = clock - 1
		pcall(vise.storage.set, "pick", TAGS[pick][1])
	end
	local now = key(KEY_PAINT) or (both and pad(PAD_PAINT)) or test > 0
	if test > 0 and seen_wall then pick, test = TAGS[test] and test or 1, 0 start(p, x, y, z, seen_wall) return end
	if now and since == nil then since, used = clock, false end
	if now and not used and since and clock - since > 0.7 then used = true erase(x, y, z) end
	if not now and since then
		if not used and seen_wall then start(p, x, y, z, seen_wall) end
		since = nil
	end
end)

vise.ui.on_hud(function()
	local text = if clock < note_at then note elseif shown then "Tag : " .. shown .. "     T paint   H change   hold T erase" else nil
	if text == nil then return end
	local w, h = vise.ui.viewport_size()
	local tw, th = vise.ui.measure_text(text)
	vise.ui.draw_rect(w / 2 - tw / 2 - 14, h * 0.9 - 8, tw + 28, th + 16, 0.03, 0.03, 0.05, 0.75, 8)
	vise.ui.draw_text(w / 2 - tw / 2, h * 0.9, text, 1, 1, 1, 1)
end)

vise.on_unload(function()
	for t in table.clone(laid) do take_away(t) end
	if job and job.sound then pcall(vise.audio.stop, job.sound) end
	can_drop()
end)
log(VERSION .. " ready, " .. #tags .. " tags")