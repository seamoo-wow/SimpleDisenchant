-- Disenchant Button
-- Hold Alt and hover a bag item to put a Disenchant button on it. Clicking the
-- button disenchants the item. Only shown when the character knows Disenchant.

local ADDON, ns = ...

local SPELL_DISENCHANT = 13262
local MODIFIER_KEYS = { LALT = true, RALT = true }
local WEAPON, ARMOR = 2, 4 -- item class IDs
local MIN_QUALITY, MAX_QUALITY = 2, 4 -- uncommon to epic

local target

local button = CreateFrame("Button", "DisenchantButtonFrame", UIParent, "SecureActionButtonTemplate")
button:SetFrameStrata("TOOLTIP")
button:RegisterForClicks("AnyUp", "AnyDown")
button:Hide()
button.icon = button:CreateTexture(nil, "ARTWORK")
button.icon:SetAllPoints()
button.icon:SetTexture(C_Spell.GetSpellTexture(SPELL_DISENCHANT))

local function Knows()
    return C_SpellBook.IsSpellKnown(SPELL_DISENCHANT)
end

-- The game says so in the item's tooltip when an item cannot be disenchanted.
local function Refused(tooltip)
    local name = tooltip:GetName()
    for i = 1, tooltip:NumLines() do
        local region = _G[name .. "TextLeft" .. i]
        local text = region and region:GetText()
        if text then
            local lower = text:lower()
            if lower:find("cannot be disenchanted", 1, true) or lower:find("can not be disenchanted", 1, true) then
                return true
            end
        end
    end
    return false
end

local function Eligible(tooltip, bag, slot)
    local link = C_Container.GetContainerItemLink(bag, slot)
    if not link then return false end
    local _, _, quality, _, _, _, _, _, _, _, _, classID = C_Item.GetItemInfo(link)
    if not quality or not classID then return false end
    if classID ~= WEAPON and classID ~= ARMOR then return false end
    if quality < MIN_QUALITY or quality > MAX_QUALITY then return false end
    return not Refused(tooltip)
end

local function ShowButton()
    if not target or InCombatLockdown() then return end
    button:ClearAllPoints()
    button:SetAllPoints(target.owner)
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", C_Spell.GetSpellName(SPELL_DISENCHANT))
    button:SetAttribute("target-bag", target.bag)
    button:SetAttribute("target-slot", target.slot)
    button:Show()
end

local function HideButton()
    if InCombatLockdown() then return end
    button:Hide()
    button:ClearAllPoints()
end

hooksecurefunc(GameTooltip, "SetBagItem", function(tooltip, bag, slot)
    target = nil
    if Knows() and Eligible(tooltip, bag, slot) then
        target = { owner = tooltip:GetOwner(), bag = bag, slot = slot }
        if IsAltKeyDown() then ShowButton() end
    end
end)

-- The button sits over the item, which hides the tooltip: keep the target then,
-- or the button hides and shows again in a loop.
GameTooltip:HookScript("OnHide", function()
    if button:IsShown() then return end
    target = nil
end)

button:SetScript("OnLeave", function()
    HideButton()
end)

local events = CreateFrame("Frame")
events:RegisterEvent("MODIFIER_STATE_CHANGED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent", function(_, event, key)
    if event == "PLAYER_REGEN_DISABLED" then
        target = nil
        HideButton()
    elseif MODIFIER_KEYS[key] then
        if IsAltKeyDown() and target and target.owner and target.owner:IsMouseOver() then
            ShowButton()
        else
            HideButton()
        end
    end
end)
