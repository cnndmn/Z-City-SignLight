-- 标记灯共用数据 / 尺寸计算（武器和实体都读这一份，避免两处写死不同的 scale）
if SERVER then AddCSLuaFile() end

Marklight = Marklight or {}

Marklight.Lamp    = "models/props_lab/lab_flourescentlight002b.mdl"   -- 灯本体（HL2 props_lab 自带）
Marklight.Grenade = "models/Items/grenadeAmmo.mdl"       -- 联合军手雷（本体 ent_hg_grenade_hl2grenade 的模型）

-- 三种灯：只差颜色，逻辑完全一样。顺序 = 武器栏里的顺序
Marklight.Colors = {
	{   -- 绿灯
		name = "Safe light",
		class = "weapon_marklight",
		glow = Color(170, 255, 180),
		tint = { 0.80, 1.00, 0.86 },
	},
	{   -- 黄灯
		name = "Special hazard light",
		class = "weapon_marklight_yellow",
		glow = Color(255, 214, 100),
		tint = { 1.00, 0.94, 0.76 },
	},
	{   -- 红灯
		name = "Danger light",
		class = "weapon_marklight_red",
		glow = Color(255, 110, 100),
		tint = { 1.00, 0.82, 0.80 },
	},
}

function Marklight.GetColor(id)
	return Marklight.Colors[id] or Marklight.Colors[1]
end

-- 携带上限：红黄绿三色**合计**最多 12 盏，但每色单独计数（例：10 绿 + 1 黄 + 1 红）
Marklight.MaxCarry = 12

-- 每盏灯在负重系统里的重量。三色统一 0.5 负重/盏（本体手雷默认是 1）。
-- 12 盏 = 6 负重。想改轻/改重只动这一个数。
Marklight.LampWeight = 0.5

-- 投出后默认不粘（false）：落地会正常弹跳/滚动，防止随手一扔就粘住卡手。
-- 想要粘住，在 ZC 行动轮盘里切「Marklight: Sticky」。
Marklight.StickyDefault = false

-- "length"：长度 = 手雷最长边的 2 倍；"width"：厚度 ≈ 手雷厚度
Marklight.Mode = "length"
Marklight.Mult = 1

local cached

-- 返回 长, 中, 短 三个尺寸
local function ModelDims(mdl)
	local ent
	if SERVER then
		ent = ents.Create("prop_dynamic")
		if not IsValid(ent) then return end
		ent:SetModel(mdl)
		ent:SetPos(Vector(0, 0, -16000))
		ent:Spawn()
	else
		ent = ClientsideModel(mdl, RENDERGROUP_OPAQUE)
		if not IsValid(ent) then return end
		ent:SetNoDraw(true)
	end

	local mn, mx = ent:GetModelBounds()
	ent:Remove()
	if not mn or not mx then return end

	local s = mx - mn
	local t = { s.x, s.y, s.z }
	table.sort(t)
	return t[3], t[2], t[1]
end

function Marklight.GetScale()
	if cached then return cached end

	local gLong, _, gShort = ModelDims(Marklight.Grenade)
	local lLong, _, lShort = ModelDims(Marklight.Lamp)

	if not gLong or not lLong or lLong <= 0 then
		cached = 0.25
		return cached
	end

	if Marklight.Mode == "width" then
		cached = (gShort / lShort) * Marklight.Mult
	else
		cached = ((gLong * 2) / lLong) * Marklight.Mult
	end

	if SERVER then
		print(string.format("[marklight] 手雷 长%.1f/短%.1f  灯 长%.1f/短%.1f  -> scale %.3f",
			gLong, gShort, lLong, lShort, cached))
	end

	return cached
end

-- 携带/叠加（照抄本体联合军手雷的思路：一个武器实体带 self.count，
-- 扔一盏减一，归零才删武器；捡到同色的并进同一个 count）
-- 区别：手雷每种最多 3；这里三色合计最多 12，且红黄绿各自记账、互不占用
if SERVER then
	-- 玩家身上某一种颜色带了几盏
	function Marklight.GetCarried(ply, colorId)
		if not IsValid(ply) then return 0 end
		local def = Marklight.GetColor(colorId)
		local wep = ply:GetWeapon(def.class)
		return IsValid(wep) and (wep.count or 0) or 0
	end

	-- 三色合计
	function Marklight.TotalCarried(ply)
		if not IsValid(ply) then return 0 end
		local total = 0
		for i = 1, #Marklight.Colors do
			total = total + Marklight.GetCarried(ply, i)
		end
		return total
	end

	function Marklight.NotifyFull(ply)
		if not IsValid(ply) or not ply.ChatPrint then return end
		-- 同一个人两秒内只提示一次，避免被引擎每帧的拾取检测刷屏
		if (ply._marklightFullAt or 0) > CurTime() then return end
		ply._marklightFullAt = CurTime() + 2
		ply:ChatPrint(string.format("标记灯带不下了（%d/%d）", Marklight.TotalCarried(ply), Marklight.MaxCarry))
	end

	-- 给玩家加 amount 盏 colorId 色的灯，自动并进同色武器；返回实际收下的数量
	function Marklight.AddLamps(ply, colorId, amount)
		if not IsValid(ply) or not ply:IsPlayer() then return 0 end

		amount = math.floor(amount or 1)
		if amount <= 0 then return 0 end

		local room = math.max(Marklight.MaxCarry - Marklight.TotalCarried(ply), 0)
		if room <= 0 then return 0 end
		amount = math.min(amount, room)

		local def = Marklight.GetColor(colorId)
		local wep = ply:GetWeapon(def.class)
		if not IsValid(wep) then
			-- ply:Give 会触发 PlayerCanPickupWeapon → 武器自己的 PickupFunc。
			-- 用个标记让那一次回调直接放行，避免 Give → PickupFunc → Give 递归。
			ply._marklightGiving = true
			wep = ply:Give(def.class)
			ply._marklightGiving = nil
			if not IsValid(wep) then return 0 end
			wep.count = 0 -- Give 时 Initialize 会先给 1，这里归零后按实际数量记
		end

		wep.count = (wep.count or 0) + amount
		if wep.UpdateWeight then wep:UpdateWeight() end
		return amount
	end

	-- 粘住 / 不粘 模式（玩家自己切换，投出的灯继承当时的模式）
	function Marklight.IsSticky(ply)
		if not IsValid(ply) then return Marklight.StickyDefault end
		local v = ply.MarklightSticky
		if v == nil then v = ply:GetNWBool("MarklightSticky", Marklight.StickyDefault) end
		return v and true or false
	end

	function Marklight.ToggleSticky(ply)
		if not IsValid(ply) then return end
		local v = not Marklight.IsSticky(ply)
		ply.MarklightSticky = v
		ply:SetNWBool("MarklightSticky", v)
		ply:ChatPrint(v and "标记灯：粘住模式" or "标记灯：不粘模式")
	end

	util.AddNetworkString("marklight_toggle_stick")

	net.Receive("marklight_toggle_stick", function(_, ply)
		Marklight.ToggleSticky(ply)
	end)

	-- 掉在地上的灯：标记成"必须主动按 E 才能捡"，避免站着碰到就反复触发拾取/满仓提示
	hook.Add("PlayerDroppedWeapon", "marklight_drop_init", function(_, wep)
		if IsValid(wep) and wep.MarklightColor then
			wep.init = true
			wep.IsSpawned = true
		end
	end)

	-- 覆盖所有"出现在世界里"的灯武器（丢在地上、生成菜单刷到地上等）：
	-- 只要它没有主人，就标成 init = true，本体 sh_weaponsinv 的拾取逻辑就会要求
	-- 玩家看着它并按 +USE（IN_USE 自动跟随改键）才会真正拾取。
	hook.Add("OnEntityCreated", "marklight_world_init", function(ent)
		if not IsValid(ent) then return end
		timer.Simple(0, function()
			if not IsValid(ent) then return end
			if ent.MarklightColor and not IsValid(ent:GetOwner()) then
				ent.init = true
				ent.IsSpawned = true
			end
		end)
	end)
end

if CLIENT then
	-- 武器栏（生成菜单分类）图标
	list.Set("ContentCategoryIcons", "Zcity Sign", "marklight_icon_yellow.png")

	-- 画质档：0 低 / 1 中 / 2 高。低配机器可以控制台 hg_marklight_quality 1 或 0
	Marklight.Quality = CreateClientConVar("hg_marklight_quality", "2", true, false,
		"标记灯画质：0 低（关自发光叠加、少光晕、少动态光）/ 1 中 / 2 高", 0, 2)

	-- ZC 行动轮盘里加一项：只拿着标记灯时出现
	hook.Add("radialOptions", "marklight_sticky_toggle", function()
		local ply = LocalPlayer()
		if not IsValid(ply) then return end

		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) or not wep.MarklightColor then return end

		local sticky = ply:GetNWBool("MarklightSticky", Marklight.StickyDefault)
		hg.radialOptions[#hg.radialOptions + 1] = {
			function()
				net.Start("marklight_toggle_stick")
				net.SendToServer()
			end,
			sticky and "Marklight: Sticky" or "Marklight: Non-stick",
		}
	end)

	-- 动态光统一在这里每帧刷新：
	--   * 放在 Think 里，灯不在画面里时也不会因为 ENT:Draw 被剔除而"光跟着消失"
	--   * 只给最近的 N 盏灯开动态光，低配不会因为 12 盏灯把动态光槽位打满
	hook.Add("Think", "marklight_dlights", function()
		local ply = LocalPlayer()
		if not IsValid(ply) then return end

		local eye = EyePos()
		local q = Marklight.Quality:GetInt()

		local list = {}
		for _, ent in ipairs(ents.FindByClass("ent_marklight")) do
			if IsValid(ent) then
				local bright, size = ent:LightParams()
				if bright then
					local d = ent:GetPos():Distance(eye)
					if d < 2500 then
						list[#list + 1] = { ent = ent, dist = d, bright = bright, size = size }
					end
				end
			end
		end
		if #list == 0 then return end

		table.sort(list, function(a, b) return a.dist < b.dist end)
		local maxLights = q >= 2 and 5 or (q >= 1 and 3 or 2)

		for i = 1, math.min(#list, maxLights) do
			local o = list[i]
			local dlight = DynamicLight(o.ent:EntIndex())
			if dlight then
				local def = Marklight.GetColor(o.ent:GetNWInt("MLColor", 1))
				local c = def.glow
				dlight.pos        = o.ent:WorldSpaceCenter()
				dlight.r          = c.r
				dlight.g          = c.g
				dlight.b          = c.b
				dlight.brightness = o.bright
				dlight.Decay      = 600
				dlight.Size       = o.size
				dlight.DieTime    = CurTime() + 0.1
			end
		end
	end)
end
