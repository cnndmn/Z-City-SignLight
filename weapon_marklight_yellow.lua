-- 黄灯：Special hazard light
if SERVER then AddCSLuaFile() end

SWEP.Base = "weapon_marklight_base"
SWEP.Category = "Zcity Sign"

SWEP.PrintName = "Special hazard light"
SWEP.MarklightColor = 2
SWEP.Spawnable = true
SWEP.SlotPos = 2

SWEP.WepSelectIcon = Material("marklight_icon_yellow.png")
SWEP.IconOverride = "marklight_icon_yellow.png"
SWEP.BounceWeaponIcon = false
