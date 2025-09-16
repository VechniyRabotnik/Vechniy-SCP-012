AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "SCP 012"
ENT.Category = "Vechniy SCP"
ENT.Spawnable = true

local LOOK_RADIUS = 500 
local KILL_RADIUS = 50 
local DAMAGE_INTERVAL = 1 

local WARNING_SOUND = "warning.wav" 
local AMBIENT_SOUND = "ambient.wav"
local WISPER_SOUND = "wisper.wav"

if SERVER then
    util.AddNetworkString("scp012_effect")
    util.AddNetworkString("scp012_effect_end")
    util.AddNetworkString("scp012_whisper")
end

function ENT:Initialize()
    self:SetModel("/models/scp012/scp_012.mdl")
    self:SetModelScale(20, 0)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)

    self.NextWhisperTime = 0
    self.NextDamageTime = 0

    --self:EmitSound("npc/roller/code2.wav") 
end

function ENT:Think()
    local players = player.GetAll()
    local inRange = {}

    for _, ply in ipairs(players) do
        if not ply:Alive() then continue end
        local dist = ply:GetPos():Distance(self:GetPos())

        if dist <= LOOK_RADIUS then
            if not ply.SCP012_Ambient then
                ply.SCP012_Ambient = CreateSound(ply, AMBIENT_SOUND)
                ply.SCP012_Ambient:Play()
            end

            local volume = 1 - (dist / LOOK_RADIUS) 
            ply.SCP012_Ambient:ChangeVolume(math.Clamp(volume, 0.1, 1), 0.2)

            local currentAng = ply:EyeAngles()
            local targetAng = (self:GetPos() - ply:GetPos()):Angle()

            local lerpSpeed = 0.05  

            local newAng = LerpAngle(lerpSpeed, currentAng, targetAng)
            ply:SetEyeAngles(newAng)

            if dist > KILL_RADIUS then
                local dir = (self:GetPos() - ply:GetPos()):GetNormal()
                local moveSpeed = 100 
                local vel = dir * moveSpeed
                ply:SetVelocity(vel)
            else
                if CurTime() >= self.NextDamageTime then
                    if not self.SoundPlaying then
                        self.SoundPlaying = true
                        self:EmitSound(WARNING_SOUND)
                    end
                    
                    local newHealth = ply:Health() - 10
                    ply:SetHealth(newHealth)

                    local effectData = EffectData()
                    effectData:SetOrigin(ply:GetPos() + Vector(0,0,40))
                    effectData:SetNormal((self:GetPos() - ply:GetPos()):GetNormalized())
                    effectData:SetColor(BLOOD_COLOR_RED)
                    effectData:SetScale(1)
                    util.Effect("BloodImpact", effectData, true, true)

                    if newHealth <= 0 then
                        ply:Kill()
                    end

                    self.NextDamageTime = CurTime() + DAMAGE_INTERVAL
                end
            end

            table.insert(inRange, ply)

            if SERVER and not ply.SCP012_Effect then
                ply.SCP012_Effect = true
                net.Start("scp012_effect")
                net.WriteVector(self:GetPos())
                net.Send(ply)
            end
        else
            if ply.SCP012_Ambient then
                ply.SCP012_Ambient:Stop()
                ply.SCP012_Ambient = nil
            end
            if SERVER and ply.SCP012_Effect then
                ply.SCP012_Effect = false
                net.Start("scp012_effect_end")
                net.Send(ply)
            end
        end
    end

    if SERVER and #inRange > 0 and CurTime() >= self.NextWhisperTime then
        local lang = GetConVar("scp012_language"):GetString()
        local phrases = SCP012_LANG[lang] or SCP012_LANG["en"]
        local phrase = phrases[math.random(#phrases)]

        local target = inRange[math.random(#inRange)]
        if IsValid(target) then
            target:ChatPrint("[SCP-012] " .. phrase)
            net.Start("scp012_whisper")
            net.Send(target)
        end

        self.NextWhisperTime = CurTime() + math.Rand(5, 12)
    end

    self:NextThink(CurTime() + 0.1)
    return true
end

function ENT:OnRemove()
    if SERVER then
        for _, ply in ipairs(player.GetAll()) do
            if ply.SCP012_Ambient then
                ply.SCP012_Ambient:Stop()
                ply.SCP012_Ambient = nil
            end
            if ply.SCP012_Effect then
                net.Start("scp012_effect_end")
                net.Send(ply)
                ply.SCP012_Effect = false
            end
        end
    end
end