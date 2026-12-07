-- 红灯：Danger light
if SERVER then AddCSLuaFile() end

SWEP.Base = "weapon_marklight_base"
SWEP.Category = "Zcity Sign"

SWEP.PrintName = "Danger light"
SWEP.MarklightColor = 3
SWEP.Spawnable = true
SWEP.SlotPos = 3

SWEP.WepSelectIcon = Material("marklight_icon_red.png")
SWEP.IconOverride = "marklight_icon_red.png"
SWEP.BounceWeaponIcon = false
