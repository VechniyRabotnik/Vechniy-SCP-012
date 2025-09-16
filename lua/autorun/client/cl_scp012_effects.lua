local EFFECT_RADIUS = 500
local SCP012_Pos = nil

net.Receive("scp012_effect", function()
    SCP012_Pos = net.ReadVector()
end)

net.Receive("scp012_effect_end", function()
    SCP012_Pos = nil
end)

net.Receive("scp012_whisper", function()
    LocalPlayer():EmitSound("wisper.wav", 50, math.random(90,110))
end)

hook.Add("RenderScreenspaceEffects", "SCP012_ScreenFX", function()
    if not SCP012_Pos then return end

    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    local dist = ply:GetPos():Distance(SCP012_Pos)
    if dist > EFFECT_RADIUS then return end

    local strength = 1 - (dist / EFFECT_RADIUS)

    local tab = {}
    tab["$pp_colour_addr"] = strength * 0.3
    tab["$pp_colour_addg"] = 0
    tab["$pp_colour_addb"] = 0
    tab["$pp_colour_brightness"] = -strength * 0.2
    tab["$pp_colour_contrast"] = 1 + strength * 0.3
    tab["$pp_colour_colour"] = 1 - strength * 0.2
    tab["$pp_colour_mulr"] = 0
    tab["$pp_colour_mulg"] = 0
    tab["$pp_colour_mulb"] = 0

    DrawColorModify(tab)

    if math.random() < strength * 0.05 then
        util.ScreenShake(ply:GetPos(), 2 * strength, 2, 0.5, 200)
    end
end)
