-- 标记灯基类：绿/黄/红三种只差颜色，逻辑全在这里
-- 手持：借本体闪光弹 c_m84.mdl 的手臂骨架（自带 throw/lowthrow 投掷序列）
--       —— 把闪光弹本体/保险片骨骼缩到 0，再把灯模型挂到右手骨骼上
-- 投掷：照本体手雷的力度与手势，去掉温雷/插销/绊线
-- 携带：照本体手雷的 self.count 叠加（扔一盏减一，归零才删武器），三色合计最多 12 盏
if SERVER then AddCSLuaFile() end

SWEP.Base       = "weapon_tpik_base"
SWEP.PrintName  = "Safe light"
SWEP.Instructions = [[A portable CQB marker light used to mark cleared rooms, routes and danger zones. Available in green (safe), yellow (special hazard) and red (danger). Two seconds after landing it lights up and stays lit.

Hold LMB/RMB to raise and aim the light; release to throw it.
R - lower the light without throwing.
E - pick up a dropped light.
ZCity action radial - toggle Marklight: Sticky / Non-stick (default is non-sticky; sticky attaches to walls, vehicles and props).
Up to 12 lights can be carried in total; each colour is counted separately.

The light breaks after taking a single 9mm hit, and can also be destroyed by buckshot, melee and explosions.]]
SWEP.Category   = "Zcity Sign"

SWEP.Spawnable  = false   -- 基类不进菜单，三个子类才可生成
SWEP.AdminOnly  = false
SWEP.MarklightColor = 1   -- 1 绿 / 2 黄 / 3 红

SWEP.HoldType   = "camera" -- 和本体闪光弹/手雷一致（同一套 c_m84 手臂）
SWEP.ViewModel  = ""
-- 两只手都跟着手臂模型的左右手骨骼走（本体手雷基类也是 setlh/setrh 全开）。
-- 只开右手的话，左手会按 HoldType 摆到脸前，第一人称会看到一只巨大的手。
SWEP.setrh      = true
SWEP.setlh      = true

local ARMS = "models/weapons/zcity/c_m84.mdl"      -- 手（含投掷动作）
local LAMP = (Marklight and Marklight.Lamp) or "models/props_lab/lab_flourescentlight002b.mdl"

SWEP.WorldModel     = LAMP     -- 掉在地上 / 世界里的样子
SWEP.WorldModelReal = ARMS     -- 拿在手上时画的手臂模型
SWEP.WorldModelExchange = false

-- c_m84 骨骼表（第 57~63 根是闪光弹零件，全部缩没；手臂保留）
SWEP.HideMeshBones = { "Spoon_M84", "Weapon_M84", "Pin_Pull", "Pin_2_M84", "Pin_M84", "Weapon", "Spoon" }
SWEP.HideMeshOnlyScale = {
	["Spoon_M84"]  = true,
	["Weapon_M84"] = true,
	["Pin_Pull"]   = true,
	["Pin_2_M84"]  = true,
	["Pin_M84"]    = true,
	["Weapon"]     = true,
	["Spoon"]      = true,
}

-- 灯相对右手的偏移（可在游戏里用 hg_marklight_pos / hg_marklight_ang 实时调）
SWEP.lampPos = Vector(0, 0, 0)
SWEP.lampAng = Angle(0, 0, 0)

SWEP.Primary.ClipSize      = -1
SWEP.Primary.DefaultClip   = -1
SWEP.Primary.Ammo          = "none"
SWEP.Secondary.ClipSize    = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Ammo        = "none"

SWEP.Slot        = 4       -- 三个灯共用同一栏区
SWEP.SlotPos     = 1
SWEP.Weight      = 0
SWEP.AutoSwitchTo   = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo    = false
SWEP.DrawCrosshair = false
SWEP.WorkWithFake  = true

-- 负重：本体 hg.CalculateWeight 逐个武器累加 wep.weight；这里三色统一 0.5/盏
-- 实例上的 weight 会按 count 重算，见 SWEP:UpdateWeight
SWEP.weight      = 0.5

SWEP.ENT         = "ent_marklight"
SWEP.ThrowSpeed  = 760   -- 929 × √0.67：落点距离再削 33%
SWEP.DeploySnd   = "buttons/button17.wav"

-- 第一人称：这几项必须和本体闪光弹（同一套 c_m84 手臂）一致，
-- 否则手臂世界模型会被画到相机后面，第一人称就看不到枪/灯。
SWEP.HoldPos      = Vector(2, 0.2, -1.5)
SWEP.HoldAng      = Angle(0, 0, 0)
SWEP.ViewBobCamBase = "ValveBiped.Bip01_R_UpperArm"
SWEP.ViewBobCamBone = "ValveBiped.Bip01_R_Hand"
SWEP.ViewPunchDiv   = 50

SWEP.AnimList = {
	-- { 序列名, 时长, 循环, 反向, 回调, 回调提前量 }
	["deploy"]  = { "base_draw", 1, false },
	-- 预备（瞄准）：照本体手雷，按住左键举到高位、按住右键举到低位，松开才真的扔
	-- 回调里再确认一次还拿着这盏灯：避免举灯途中切枪、回调迟到又把灯"重新上膛"
	["pullbackhigh"] = { "pullbackhigh", 1.5, false, false, function(self)
		local owner = self:GetOwner()
		if not IsValid(owner) or owner:GetActiveWeapon() ~= self then return end
		self.ReadyToThrow = true
	end, 0.8 },
	["pullbacklow"]  = { "pullbacklow",  1.5, false, false, function(self)
		local owner = self:GetOwner()
		if not IsValid(owner) or owner:GetActiveWeapon() ~= self then return end
		self.IsLowThrow = true
		self.ReadyToThrow = true
	end, 0.8 },
	["attack"]  = { "throw",     0.8,  false, false, function(self) self:ThrowLamp(1)    end, 0.65 },
	["attack2"] = { "lowthrow",  0.8,  false, false, function(self) self:ThrowLamp(0.55) end, 0.6 },
}

function SWEP:CanPrimaryAttack()
	return true
end

-- 携带数量（服务器权威，和本体手雷的 self.count 一样：扔一盏减一，归零删武器）
function SWEP:Initialize()
	self:SetHold(self.HoldType)
	self.count = self.count or 1
	self.init = false -- 新给到手上的武器不需要按 E；掉到地上后会被标记成 init = true
	if SERVER then self:UpdateWeight() end
end

-- 负重按"盏数"算，实例字段会盖过上面的 SWEP.weight
function SWEP:UpdateWeight()
	if not SERVER then return end
	self.weight = math.max(self.count or 0, 0) * (Marklight.LampWeight or 1)
end

-- 捡起地上掉落的"武器实体"时并入同色堆叠（本体 PlayerCanPickupWeapon 会调这个）
-- 注意：ply:Give 也会触发这个 hook。这里绝对不能再去 ply:Give / 调 AddLamps，
-- 否则就是 Give → PickupFunc → Give 的无限递归（[light] stack overflow 就是这么来的）。
function SWEP:PickupFunc(ply)
	if not SERVER then return false end
	if not IsValid(ply) then return false end
	if ply._marklightGiving then return false end -- 这把是我们的 AddLamps 正在 Give 的，放行

	-- 地上的灯必须玩家主动看着它按 E 才捡：避免站着碰到就每帧触发拾取/满仓提示
	if self.init and not (ply:GetUseEntity() == self and ply:KeyDown(IN_USE)) then
		return true -- true = 阻止引擎自动拾取
	end

	local def = Marklight.GetColor(self.MarklightColor or 1)
	local existing = ply:GetWeapon(def.class)

	-- 引擎正在把"这一把"发给玩家：放手让 Give 自己完成
	if existing == self then return false end

	-- 身上没有同色武器：交给引擎正常拾取（这把武器自己的 count 会被保留）
	if not IsValid(existing) then
		if Marklight.TotalCarried(ply) + (self.count or 1) > Marklight.MaxCarry then
			Marklight.NotifyFull(ply)
			return true -- 整堆放不下，别捡
		end
		return false
	end

	-- 已有同色武器：把地上的并进去（能收多少收多少，剩下的继续留在地上）
	local room = Marklight.MaxCarry - Marklight.TotalCarried(ply)
	if room <= 0 then
		Marklight.NotifyFull(ply)
		return true
	end

	local amount = math.min(self.count or 1, room)
	existing.count = (existing.count or 0) + amount
	if existing.UpdateWeight then existing:UpdateWeight() end

	self.count = (self.count or 1) - amount
	if self.count < 1 then
		self:Remove()
	else
		self:UpdateWeight()
	end
	return true
end

-- 本体手雷的按键查询写法
function SWEP:KeyDown(key)
	local owner = self:GetOwner()
	return IsValid(owner) and owner:KeyDown(key) or false
end

-- 左键：先把灯举起来瞄准（不扔），松开才扔 —— 参考本体手雷的预备机制
function SWEP:PrimaryAttack()
	if self.ReadyToThrow or self.InThrowing or (self.CoolDown or 0) > CurTime() then return end
	self.CoolDown = CurTime() + 1
	self.IsLowThrow = false
	self:PlayAnim("pullbackhigh")
	self:SetNextPrimaryFire(CurTime() + 1)
end

-- 右键：低位预备（低手抛），松开才扔
function SWEP:SecondaryAttack()
	if self.ReadyToThrow or self.InThrowing or (self.CoolDown or 0) > CurTime() then return end
	self.CoolDown = CurTime() + 1
	self:PlayAnim("pullbacklow")
	self:SetNextSecondaryFire(CurTime() + 1)
end

-- 松开按键 → 真正投出（和本体手雷一致）
function SWEP:ThinkAdd()
	if not SERVER then return end
	if not self.ReadyToThrow or self.InThrowing then return end

	local holding = self:KeyDown(self.IsLowThrow and IN_ATTACK2 or IN_ATTACK)
	if holding then return end

	self.InThrowing = true
	self:PlayAnim(self.IsLowThrow and "attack2" or "attack")
end

-- 切换武器：取消预备，不把灯丢出去
function SWEP:Holster(wep)
	if SERVER then
		self.ReadyToThrow = false
		self.IsLowThrow = false
		self.InThrowing = false
	end
	return true
end

-- 按 R 取消瞄准（本体手雷是按 R 把保险销插回去；已经松手脱出的不再拦）
function SWEP:Reload()
	if not SERVER then return end
	if not self.ReadyToThrow or self.InThrowing then return end

	self.ReadyToThrow = false
	self.IsLowThrow = false
	self:PlayAnim("deploy")
end

-- 把灯扔出去
function SWEP:ThrowLamp(power)
	if not SERVER then return end
	if not self.ENT then return end

	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local ent = ents.Create(self.ENT)
	if not IsValid(ent) then return end

	local aim = ply:GetAimVector()
	ent:SetPos(ply:EyePos() + aim * 24) -- 出手点放在身体外，避免卡在自己碰撞盒里
	ent:SetAngles(ply:EyeAngles())
	ent:SetOwner(ply)
	ent:SetNWInt("MLColor", self.MarklightColor or 1) -- 落地实体记住自己是哪种颜色
	ent.MLColor = self.MarklightColor or 1            -- 同时用普通字段兜底，Spawn 后 Initialize 再写一次
	ent.ThrowArmed = true               -- 只有扔出去的才在 2 秒后点亮
	ent.NoPickup = true                 -- 投出去的灯就留在原地，任何人都不能收回
	ent.Sticky = Marklight.IsSticky(ply) -- 轮盘里切换的"粘住/不粘"模式
	ent:Spawn()
	ent:Activate()

	local phys = ent:GetPhysicsObject()
	if IsValid(phys) then
		phys:SetVelocity(aim * (self.ThrowSpeed * (power or 1)) + ply:GetVelocity())
		phys:AddAngleVelocity(Vector(math.Rand(-200, 200), math.Rand(-200, 200), math.Rand(-200, 200)))
	end

	ply:EmitSound("weapons/m67/m67_throw_01.wav", 90, math.random(95, 105))
	ply:ViewPunch(Angle(3, 0, 0))
	ply:AnimRestartGesture(GESTURE_SLOT_GRENADE, ACT_HL2MP_GESTURE_RANGE_ATTACK_GRENADE, true)

	-- 投出后清掉预备状态；投掷动画还在播，给一点冷却避免连点
	self.ReadyToThrow = false
	self.IsLowThrow = false
	self.InThrowing = false
	self.CoolDown = math.max(self.CoolDown or 0, CurTime() + 0.4)

	-- 消耗一盏；还有剩余就留在手里，扔完最后一盏才切回空手（和本体手雷一致）
	self.count = math.max((self.count or 1) - 1, 0)
	self:UpdateWeight()

	local wep = self
	if self.count < 1 then
		timer.Simple(0.35, function()
			if not IsValid(wep) then return end
			if (wep.count or 0) >= 1 then return end -- 这 0.35 秒里又把灯捡回来了，别删
			if IsValid(ply) and ply:IsPlayer() and ply:GetActiveWeapon() == wep and IsValid(ply:GetWeapon("weapon_hands_sh")) then
				ply:SelectWeapon("weapon_hands_sh")
			end
			wep:Remove()
		end)
	else
		timer.Simple(0.35, function()
			if not IsValid(wep) then return end
			wep:PlayAnim("deploy") -- 还有灯：收一下投掷动作，继续握在手里
		end)
	end
end

if CLIENT then
	-- 掉在地上的武器：自己画一盏按比例缩好的灯（不然会用原始尺寸的大灯管）
	function SWEP:DrawWorldModel()
		if IsValid(self:GetOwner()) then return end

		if not IsValid(self.droppedLamp) then
			local lm = ClientsideModel(LAMP, RENDERGROUP_OPAQUE)
			lm:SetNoDraw(true)
			lm:SetModelScale((Marklight and Marklight.GetScale and Marklight.GetScale()) or 0.25)
			self.droppedLamp = lm
			self:CallOnRemove("marklight_dropped", function()
				if IsValid(lm) then lm:Remove() end
			end)
		end

		local lm = self.droppedLamp
		lm:SetRenderOrigin(self:GetPos())
		lm:SetRenderAngles(self:GetAngles())
		lm:SetupBones()
		lm:DrawModel()
	end

	-- 把灯画在"掌心"（手臂模型摆好姿势之后才画，所以跟着手走）
	function SWEP:DrawPostWorldModel()
		local wm = self:GetWM()
		if not IsValid(wm) then return end
		if wm:GetModel() ~= self.WorldModelReal then return end -- 掉在地上时画 WorldModel，不重复画灯

		-- 关键：用 c_m84 里"握在掌心的那颗雷"的骨骼（Weapon_M84），
		-- 而不是 ValveBiped.Bip01_R_Hand（那是手腕）。挂手腕会让灯停在
		-- 小臂/胸前，看起来像浮着没被握住；挂雷骨骼才在掌心里。
		local bi = wm:LookupBone("Weapon_M84") or wm:LookupBone("ValveBiped.Bip01_R_Hand")
		if not bi then return end
		local m = wm:GetBoneMatrix(bi)
		if not m then return end

		if not IsValid(self.lampModel) then
			local lm = ClientsideModel(LAMP, RENDERGROUP_OPAQUE)
			lm:SetNoDraw(true)
			lm:SetModelScale((Marklight and Marklight.GetScale and Marklight.GetScale()) or 0.25)
			self.lampModel = lm
			self:CallOnRemove("marklight_lamp", function()
				if IsValid(lm) then lm:Remove() end
			end)
		end

		local pos, ang = LocalToWorld(self.lampPos, self.lampAng, m:GetTranslation(), m:GetAngles())
		local lm = self.lampModel
		lm:SetRenderOrigin(pos)
		lm:SetRenderAngles(ang)
		lm:SetupBones()
		lm:DrawModel()
	end

	-- 调试用：hg_marklight_pos "0 0 0" / hg_marklight_ang "0 0 0"（三种灯共用一套偏移）
	local cvPos = CreateClientConVar("hg_marklight_pos", "0 0 0", true, false, "标记灯相对右手的位移")
	local cvAng = CreateClientConVar("hg_marklight_ang", "0 0 0", true, false, "标记灯相对右手的角度")

	hook.Add("Think", "hg_marklight_pose", function()
		local ply = LocalPlayer()
		if not IsValid(ply) then return end
		for _, wep in ipairs(ply:GetWeapons()) do
			if wep.MarklightColor then                 -- 三种灯任意一种拿在手上都套用
				wep.lampPos = Vector(cvPos:GetString())
				wep.lampAng = Angle(cvAng:GetString())
			end
		end
	end)
end
