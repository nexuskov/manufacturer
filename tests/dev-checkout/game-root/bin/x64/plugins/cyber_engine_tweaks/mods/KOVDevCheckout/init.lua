local visible = false
local feedback = ""
local selectedLabel = ""
local tier = 0
local tiers = {"Tier 5", "Tier 5+", "Tier 5++"}
local statuses = {[0] = "In transit", [1] = "Ready", [2] = "Collected"}

local function getSystem()
    if not Game.GetPlayer() then return nil end
    local container = Game.GetScriptableSystemsContainer()
    return container and container:Get(CName.new("KOV.DevCheckout.KOVDevCheckoutSystem"))
end

registerForEvent("onOverlayOpen", function()
    visible = true
    feedback = ""
end)

registerForEvent("onOverlayClose", function()
    visible = false
    selectedLabel = ""
    local system = getSystem()
    if system then system:ClearQuote() end
end)

local function drawCheckout(system, credits)
    ImGui.Text("Available: " .. credits .. " test credits")
    if ImGui.Button(tiers[tier + 1] .. " (change)") then
        tier = (tier + 1) % #tiers
        system:ClearQuote()
        selectedLabel = ""
    end

    local available = 0
    for index = 0, system:ProductCount() - 1 do
        local key = system:ProductKey(index)
        if key and key ~= "" then
            available = available + 1
            local name = system:ProductName(index)
            if ImGui.Button("Quote " .. name .. "##" .. key) then
                local price = system:PrepareQuote(key, tier)
                selectedLabel = name .. " / " .. tiers[tier + 1]
                feedback = price > 0 and "" or "Product unavailable."
            end
        end
    end
    if available == 0 then ImGui.Text("No validated products. Check the KOV catalogue log.") end

    local price = system:QuotedPrice()
    if price > 0 then
        ImGui.Text(selectedLabel .. " | " .. price .. " test credits")
        if price > credits then
            ImGui.Text("Insufficient test credits.")
        elseif ImGui.Button("Confirm sandbox purchase") then
            feedback = system:Checkout() and "Order placed. Delivery takes one game minute."
                or "Checkout changed or the save is unavailable. Request a new quote."
            selectedLabel = ""
        end
        ImGui.SameLine()
        if ImGui.Button("Discard quote") then
            system:ClearQuote()
            selectedLabel = ""
        end
    end

    ImGui.Separator()
    ImGui.Text("Orders in this save: " .. system:ParcelCount())
    for index = 0, system:ParcelCount() - 1 do
        local status = system:ParcelStatus(index)
        ImGui.Text("#" .. (index + 1) .. " " .. system:ParcelLabel(index) .. " | " ..
            (statuses[status] or "Unavailable"))
        if status == 1 and ImGui.Button("Collect test parcel##" .. index) then
            feedback = system:Collect(index) and "Test parcel collected. Receipt saved."
                or "Parcel could not be collected."
        end
    end
    if feedback ~= "" then ImGui.TextWrapped(feedback) end
end

registerForEvent("onDraw", function()
    if not visible then return end
    if ImGui.Begin("KOV Development Checkout") then
        ImGui.Text("Sandbox only. Eddies and inventory are untouched.")
        local system = getSystem()
        local credits = system and system:Credits() or -1
        if credits >= 0 then
            drawCheckout(system, credits)
        else
            ImGui.Text("Load a playable save to begin.")
        end
    end
    ImGui.End()
end)
