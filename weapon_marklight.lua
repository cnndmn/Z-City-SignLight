-- 绿灯：Safe light
if SERVER then AddCSLuaFile() end

SWEP.Base = "weapon_marklight_base"
SWEP.Category = "Zcity Sign"

SWEP.PrintName = "Safe light"
SWEP.MarklightColor = 1
SWEP.Spawnable = true
SWEP.SlotPos = 1

SWEP.WepSelectIcon = Material("marklight_icon_green.png")
SWEP.IconOverride = "marklight_icon_green.png"
SWEP.BounceWeaponIcon = false
