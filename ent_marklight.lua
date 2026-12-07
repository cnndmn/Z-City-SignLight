-- 标记灯实体：投出后可碰撞、可撞响、可被子弹/冷兵器/爆炸打坏；投出即锁定，不能收回
if SERVER then AddCSLuaFile() end

ENT.Type      = "anim"
ENT.Base      = "base_gmodentity"
ENT.PrintName = "标记灯"
ENT.Category  = "Zcity Sign"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

local GLOW      = Material("sprites/light_glow02_add")
local LAMP      = (Marklight and Marklight.Lamp) or "models/props_lab/lab_flourescentlight002b.mdl"
local COLOR     = Color(170, 255, 180)  -- 浅绿
local ARM_DELAY = 2                     -- 出手后几秒点亮（之后一直亮）
local HP_MAX    = 25                    -- 9x19mm Parabellum 单发 25 伤害（sh_ammostuff.lua 里 Damage=25）

-- 光强（DynamicLight 的 brightness：1 很暗，5 已经很亮，10+ 会晃眼）
local BASE_BRIGHT  = 3.0    -- 稳定后的亮度
local FLASH_BRIGHT = 5.0    -- 刚点亮那一下的亮度
local FLASH_TIME_MIN = 4    -- 衰减耗时下限（秒）
local FLASH_TIME_MAX = 6    -- 衰减耗时上限（秒），每盏灯在这个区间里各取一个
local BASE_SIZE    = 200    -- 稳定时的动态光半径
local FLASH_SIZE   = 320    -- 刚点亮时的动态光半径
local BREATH_AMP   = 0.16   -- 呼吸幅度 ±16%
local BREATH_HZ    = 0.22   -- 呼吸频率：每秒 0.22 次（约 4.5 秒一轮）
local JITTER_AMP   = 0.05   -- 随机抖动 ±5%，让每盏灯的呼吸不一样

if SERVER then
	function ENT:Initialize()
		self:SetModel(LAMP)
		self:SetModelScale((Marklight and Marklight.GetScale and Marklight.GetScale()) or 0.25)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetCollisionGroup(COLLISION_GROUP_INTERACTIVE)
		self:SetUseType(SIMPLE_USE)
		self:SetHealth(HP_MAX)
		self.HP = HP_MAX
		self:SetNWInt("MLColor", self.MLColor or self:GetNWInt("MLColor", 1))

		local phys = self:GetPhysicsObject()
		if not IsValid(phys) then
			self:PhysicsInitBox(self:OBBMins(), self:OBBMaxs())
			phys = self:GetPhysicsObject()
		end
		if IsValid(phys) then
			phys:SetMass(5) -- 和联合军手雷 ent_hg_grenade 一致（本体也是 5）
			phys:SetMaterial("metal")
		end

		self.NextClink = 0
		self.SpawnTime = CurTime()

		-- 只有"用手持灯左/右键扔出去"的才点亮；被丢弃生成的是武器实体，根本不会进这个类
		if self.ThrowArmed then
			timer.Simple(ARM_DELAY, function()
				if not IsValid(self) then return end
				self:SetNWBool("Armed", true)
				self:SetNWFloat("ArmTime", CurTime())
			end)
		end
	end

	-- 粘住模式：撞到会动的实体就焊上去，撞到世界就冻结；不粘模式是原来的跌落弹跳
	function ENT:PhysicsCollide(data, phys)
		if self.Sticky and not self.Stuck
			and (self.SpawnTime or 0) + 0.1 < CurTime()
			and data.Speed > 60
			and not (IsValid(data.HitEntity) and (data.HitEntity:IsPlayer() or data.HitEntity:IsNPC()))
		then
			self:Stick(data)
			return
		end

		if (self.NextClink or 0) > CurTime() then return end
		if data.Speed < 120 then return end
		self.NextClink = CurTime() + 0.2
		self:EmitSound("physics/metal/metal_solid_impact_hard" .. math.random(1, 3) .. ".wav", 60, math.random(90, 110))
	end

	-- 粘住：撞到会动的实体（车、箱子、可搬道具）就记住相对位置，每帧跟过去；
	-- 撞到世界/静态物体就直接冻结。
	-- 不用 weld/parent：weld 有时不跟随（冬眠后不醒），parent 会让灯变非实体、打不中。
	function ENT:Stick(data)
		if self.Stuck then return end
		self.Stuck = true

		local p = self:GetPhysicsObject()
		if IsValid(p) then
			p:SetVelocity(Vector(0, 0, 0))
			p:SetAngleVelocity(Vector(0, 0, 0))
			p:EnableMotion(false)
		end

		local hit = data.HitEntity
		if IsValid(hit) and not hit:IsWorld() and IsValid(hit:GetPhysicsObject()) then
			self.AttachedTo = hit
			self.AttachPos = hit:WorldToLocal(self:GetPos())
			self.AttachAng = hit:WorldToLocalAngles(self:GetAngles())
			-- 灯虽然冻结了但还是实体（能被打），别再让它在物理上挡住载具/箱子
			constraint.NoCollide(self, hit, 0, 0, true)
		end

		self:EmitSound("physics/metal/metal_solid_impact_hard" .. math.random(1, 3) .. ".wav", 55, math.random(85, 105))
	end

	-- 跟着粘到的实体走；粘到的实体没了就把灯放开让它掉下来
	function ENT:Think()
		if not SERVER then return end

		local parent = self.AttachedTo
		if parent ~= nil then
			if IsValid(parent) then
				self:SetPos(parent:LocalToWorld(self.AttachPos))
				self:SetAngles(parent:LocalToWorldAngles(self.AttachAng))
			else
				self.AttachedTo = nil
				local p = self:GetPhysicsObject()
				if IsValid(p) then
					p:EnableMotion(true)
					p:Wake()
				end
			end
		end

		self:NextThink(CurTime())
		return true
	end

	-- 只吃 子弹 / 破片爆炸 / 冷兵器；其它伤害类型完全不掉血
	function ENT:OnTakeDamage(dm)
		if self.Broken then return end

		local t = dm:GetDamageType()
		local ok = bit.band(t, DMG_BULLET) ~= 0
			or bit.band(t, DMG_BUCKSHOT) ~= 0
			or bit.band(t, DMG_CLUB) ~= 0
			or bit.band(t, DMG_SLASH) ~= 0
			or bit.band(t, DMG_BLAST) ~= 0
		if not ok then return end

		self.HP = (self.HP or HP_MAX) - dm:GetDamage()
		if self.HP <= 0 then
			self:Break()
		else
			self:SetHealth(self.HP)
		end
	end

	function ENT:Break()
		if self.Broken then return end
		self.Broken = true
		self:SetNWBool("Armed", false)
		self:EmitSound("physics/glass/glass_sheet_break" .. math.random(1, 3) .. ".wav", 70, math.random(95, 105))
		self:Remove()
	end

	-- 投出去的灯就锁在原地：不能收回（只有"丢弃武器"生成的是武器实体，才能捡）
	function ENT:Use(ply)
		if self.Broken or not IsValid(ply) or not ply:IsPlayer() then return end
		if (self.NextUse or 0) > CurTime() then return end
		self.NextUse = CurTime() + 0.4

		if self.NoPickup then
			ply:ChatPrint("投出的标记灯无法收回")
			return
		end

		local took = Marklight.AddLamps(ply, self:GetNWInt("MLColor", 1), 1)
		if took <= 0 then
			Marklight.NotifyFull(ply) -- 身上已经带满 12 盏，捡不起来
			return
		end

		self:Remove()
	end
end

-- 每盏灯的衰减耗时固定落在 4~6 秒之间（按 EntIndex 取，不重算、不会抖动）
function ENT:GetFlashTime()
	if not self.flashTime then
		self.flashTime = FLASH_TIME_MIN + ((self:EntIndex() * 0.37) % 1) * (FLASH_TIME_MAX - FLASH_TIME_MIN)
	end
	return self.flashTime
end

-- 客户端：只负责画。亮度完全由 ArmTime 推算，没有计时器、没有到期
-- 曲线：点亮瞬间爆亮 → 二次缓出衰减到稳定亮度 → 再叠加慢呼吸 + 微抖动
function ENT:LightParams()
	if not self:GetNWBool("Armed") then return end

	local t = CurTime() - self:GetNWFloat("ArmTime", 0)
	if t < 0 then return end

	local k    = math.Clamp(t / self:GetFlashTime(), 0, 1)
	local ease = (1 - k) * (1 - k)                       -- 1 → 0，前段最亮

	local bright = BASE_BRIGHT + (FLASH_BRIGHT - BASE_BRIGHT) * ease
	local size   = BASE_SIZE   + (FLASH_SIZE   - BASE_SIZE)   * ease

	-- 每盏灯一个固定相位，避免所有灯同步呼吸
	local phase  = (self:EntIndex() * 0.61) % 1
	local breath = math.sin((t * BREATH_HZ + phase) * math.pi * 2)
	local jitter = math.sin(t * 11.3 + phase * 6.1) * 0.5 + math.sin(t * 4.7 + phase * 3.3) * 0.5

	bright = bright * (1 + BREATH_AMP * breath + JITTER_AMP * jitter)
	size   = size   * (1 + BREATH_AMP * 0.5 * breath)

	return math.max(bright, 0), size
end

-- 灯的局部长轴：把辉光沿着灯管铺开，而不是在灯顶戳一个光点
local function LampAxis(ent)
	local mn, mx = ent:GetModelBounds()
	local s = ent:GetModelScale() or 1
	mn, mx = mn * s, mx * s -- GetModelBounds 是未缩放的，乘上模型缩放才是世界尺寸
	local size = mx - mn
	local axis, len
	if size.x >= size.y and size.x >= size.z then
		axis, len = Vector(1, 0, 0), size.x
	elseif size.y >= size.z then
		axis, len = Vector(0, 1, 0), size.y
	else
		axis, len = Vector(0, 0, 1), size.z
	end
	return (mn + mx) * 0.5, axis, len
end

function ENT:Draw()
	local def = (Marklight and Marklight.GetColor and Marklight.GetColor(self:GetNWInt("MLColor", 1)))
		or { glow = COLOR, tint = { 0.80, 1.00, 0.86 } }

	render.SetColorModulation(def.tint[1], def.tint[2], def.tint[3]) -- 灯壳染色
	self:DrawModel()
	render.SetColorModulation(1, 1, 1)

	local bright = self:LightParams()
	if not bright then return end

	local q = (Marklight.Quality and Marklight.Quality:GetInt()) or 2
	local dist = self:GetPos():Distance(EyePos())

	local c = def.glow
	local k = math.Clamp(bright / BASE_BRIGHT, 0.35, 1.6) -- 相对稳定亮度的倍率

	-- 整灯发光：把灯的模型本身再用加法混合叠一层（低画质/太远就省掉这次 DrawModel）
	if q >= 1 and dist < 1800 then
		render.SetColorModulation(c.r / 255, c.g / 255, c.b / 255)
		render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE, BLENDFUNC_ADD)
		render.SetBlend(math.Clamp(0.35 * k, 0, 1))
		self:DrawModel()
		render.OverrideBlend(false)
		render.SetBlend(1)
		render.SetColorModulation(1, 1, 1)
	end

	-- 沿灯管铺辉光（按画质/距离递减；动态光已经挪到核心的 Think 里，灯不在画面也会亮）
	local sprites = q >= 2 and 7 or (q >= 1 and 4 or 2)
	if dist > 1500 then sprites = math.min(sprites, 3) end
	if dist > 2500 then sprites = 0 end

	if sprites > 0 then
		local center, axis, len = LampAxis(self)
		local rad = math.Clamp(len * 0.22, 8, 28)
		render.SetMaterial(GLOW)
		for i = 0, sprites - 1 do
			local f = (i / math.max(sprites - 1, 1) - 0.5) * 0.88
			local p = self:LocalToWorld(center + axis * (len * f))
			render.DrawSprite(p, rad * 2, rad * 2, Color(c.r, c.g, c.b, math.Clamp(110 * k, 40, 255)))
		end
	end
end
