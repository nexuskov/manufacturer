local visible = false
local feedback = ""
local selectedLabel = ""
local quote
local tier = 0
local unknownCharge = false
local tiers = {"Tier 5", "Tier 5+", "Tier 5++"}
local statuses = {
    [0] = "Pending payment", [1] = "Paid", [2] = "Processing", [3] = "In transit",
    [4] = "Ready", [5] = "Collected", [6] = "Cancelled", [7] = "Refund pending",
    [8] = "Refunded", [9] = "Recovery required"
}

local function getServices()
    if not Game.GetPlayer() then return nil end
    local container = Game.GetScriptableSystemsContainer()
    if not container then return nil end
    return container:Get(CName.new("KOV.Core.KOVOrderStore")),
        container:Get(CName.new("KOV.DevCheckout.KOVDevCheckoutSystem"))
end

local function clearQuote(store)
    if quote and store then store:DiscardQuote(quote) end
    quote = nil
    selectedLabel = ""
end

registerForEvent("onOverlayOpen", function()
    visible = true
    feedback = ""
end)

registerForEvent("onOverlayClose", function()
    visible = false
    unknownCharge = false
    clearQuote(getServices())
end)

local function drawCheckout(store, dev, effects, credits)
    ImGui.Text("Available: " .. credits .. " test credits")
    if ImGui.Button(tiers[tier + 1] .. " (change)") then
        tier = (tier + 1) % #tiers
        clearQuote(store)
    end

    local available = 0
    for index = 0, dev:ProductCount() - 1 do
        local key = dev:ProductKey(index)
        if key and key ~= "" then
            available = available + 1
            local name = dev:ProductName(index)
            if ImGui.Button("Quote " .. name .. "##" .. key) then
                clearQuote(store)
                quote = store:Quote(key, tier)
                if store:QuotePrice(quote) > 0 then
                    selectedLabel = name .. " / " .. tiers[tier + 1]
                    feedback = ""
                else
                    clearQuote(store)
                    feedback = "Product unavailable."
                end
            end
        end
    end
    if available == 0 then ImGui.Text("No validated products. Check the KOV catalogue log.") end

    local price = quote and store:QuotePrice(quote) or 0
    if price > 0 then
        ImGui.Text(selectedLabel .. " | " .. price .. " test credits")
        if price > credits then
            ImGui.Text("Insufficient test credits.")
        elseif ImGui.Button("Confirm sandbox purchase") then
            effects:SetUnknownCharge(unknownCharge)
            feedback = store:Checkout(quote, effects) and "Order placed. Delivery takes one game minute."
                or "Checkout did not complete. Check the order status or request a new quote."
            effects:SetUnknownCharge(false)
            unknownCharge = false
            clearQuote(store)
        end
        ImGui.SameLine()
        if ImGui.Button("Discard quote") then clearQuote(store) end
    end
    if ImGui.Button(unknownCharge and "Next charge: unknown result" or "Next charge: normal") then
        unknownCharge = not unknownCharge
    end

    ImGui.Separator()
    ImGui.Text("Core orders in this save: " .. store:OrderCount())
    for index = 0, store:OrderCount() - 1 do
        local label = store:OrderLabel(index)
        if label ~= "" then
            local status = store:DeliveryStatus(index)
            ImGui.Text("#" .. (index + 1) .. " " .. label .. " | " .. (statuses[status] or "Unavailable"))
            if status == 4 and ImGui.Button("Collect test parcel##" .. index) then
                feedback = store:Collect(index, effects) and "Test parcel collected. Receipt saved."
                    or "Parcel could not be collected."
            end
        end
    end
    if feedback ~= "" then ImGui.TextWrapped(feedback) end
end

registerForEvent("onDraw", function()
    if not visible then return end
    if ImGui.Begin("KOV Development Checkout") then
        ImGui.Text("Sandbox only. Eddies and inventory are untouched.")
        local store, dev = getServices()
        local effects = dev and dev:Effects()
        local credits = store and effects and store:Credits(effects) or -1
        if credits >= 0 then
            drawCheckout(store, dev, effects, credits)
        else
            clearQuote(store)
            ImGui.Text("Load a playable save with the matching Core build.")
        end
    end
    ImGui.End()
end)
