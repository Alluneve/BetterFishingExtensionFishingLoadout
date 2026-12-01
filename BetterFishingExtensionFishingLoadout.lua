local SET_NAME = "Fishing"
local SET_ICON = 136245 -- Trade_Fishing
local POPUP_NAME = "FISHINGLOADOUT_WELCOME"
local MAIN_HAND_SLOT = 16

local frame = CreateFrame("Frame")
-- Welcome popup
StaticPopupDialogs[POPUP_NAME] = {
    text = "Welcome to Better Fishing Extension: Fishing Loadout!\n\n"
        .. "A Fishing equipment set has been created using your currently equipped main-hand weapon. All other slots are ignored.\n\n"
        .. "Equip your fishing pole, open the Equipment Manager and save the Fishing set.\n\n"
        .. "Your Better Fishing keybind will now equip the Fishing set before fishing.\n\n"
        .. "You can customize the Fishing equipment set at any time.",
    button1 = OKAY,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Equipment set initialization
local function ApplyIgnoredSlots()
    C_EquipmentSet.ClearIgnoredSlotsForSave()

    for slot = 1, 19 do
        if slot ~= MAIN_HAND_SLOT then
            C_EquipmentSet.IgnoreSlotForSave(slot)
        end
    end
end

local function VerifyIgnoredSlots(setID)
    local ignored = C_EquipmentSet.GetIgnoredSlots(setID)

    if not ignored then
        return false
    end

    for slot = 1, 19 do
        if slot == MAIN_HAND_SLOT then
            if ignored[slot] then
                return false
            end
        elseif not ignored[slot] then
            return false
        end
    end

    return true
end

local function InitializeEquipmentSet()
    if C_EquipmentSet.GetEquipmentSetID(SET_NAME) ~= nil then
        return
    end

    ApplyIgnoredSlots()
    C_EquipmentSet.CreateEquipmentSet(SET_NAME, SET_ICON)

    local setID = C_EquipmentSet.GetEquipmentSetID(SET_NAME)

    if setID == nil then
        C_EquipmentSet.ClearIgnoredSlotsForSave()
        print("Fishing Loadout: Could not create the Fishing equipment set.")
        return
    end

    -- Creation may reset the ignored-slot flags.
    ApplyIgnoredSlots()
    C_EquipmentSet.SaveEquipmentSet(setID)
    C_EquipmentSet.ClearIgnoredSlotsForSave()

    if VerifyIgnoredSlots(setID) then
        StaticPopup_Show(POPUP_NAME)
    else
        print("Fishing Loadout: Failed to save ignored slots. Please configure the Fishing set manually.")
    end
end

-- Equipment set safety check
local function CanEquipFishingSet(setID)
    local ignored = C_EquipmentSet.GetIgnoredSlots(setID)
    local items = C_EquipmentSet.GetItemIDs(setID)

    if not ignored or not items then
        return false
    end

    -- Prevent accidental unequipping of existing gear.
    for slot = 1, 19 do
        if slot ~= MAIN_HAND_SLOT and not ignored[slot] then
            local itemID = items[slot]

            if (not itemID or itemID <= 1)
                and GetInventoryItemID("player", slot) then
                return false
            end
        end
    end

    return true
end

-- Fishing loadout equipment request
local function EquipFishingLoadout()
    if InCombatLockdown() then
        return false
    end

    local setID = C_EquipmentSet.GetEquipmentSetID(SET_NAME)

    if setID == nil then
        return false
    end

    local _, _, _, isEquipped =
        C_EquipmentSet.GetEquipmentSetInfo(setID)

    if isEquipped then
        return false
    end

    if not CanEquipFishingSet(setID) then
        print("Fishing Loadout: Equipment swap cancelled by safety check.")
        return true
    end

    if C_EquipmentSet.UseEquipmentSet(setID) then
        UIErrorsFrame:AddMessage(
            "Don't forget to re-equip your combat gear when done fishing!",
            1, 1, 1
        )
    else
        print("Fishing Loadout: Could not equip fishing loadout.")
    end

    return true
end

-- Better Fishing function injection
local function InitializeKeybind()
    local originalRun = BetterFishing_Run

    if type(originalRun) ~= "function" then
        print("Fishing Loadout: BetterFishing_Run not found.")
        return
    end

    _G.BetterFishing_Run = function(...)
        if EquipFishingLoadout() then
            return
        end

        return originalRun(...)
    end
end

-- Addon initialization

frame:RegisterEvent("PLAYER_LOGIN")

frame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")

    if not C_EquipmentSet
        or not C_EquipmentSet.GetEquipmentSetID then
        return
    end

    InitializeEquipmentSet()
    InitializeKeybind()
end)