-- Run from the repository root with Lua 5.4. CET and REDscript services are stubbed.
local events, messages = {}, {}
local click, balance, quote, order, status
local nextQuote = 10
local store, dev, effects = {}, {}, {}

function dev:Effects() return effects end
function dev:ProductCount() return 1 end
function dev:ProductKey() return "kov.fixture/sample" end
function dev:ProductName() return "Sample" end
function effects:SetUnknownCharge(value) self.unknown = value end

function store:Credits(adapter) assert(adapter == effects); return balance end
function store:Quote(key, tier)
    assert(key == "kov.fixture/sample" and tier == 0)
    nextQuote = nextQuote + 1
    quote = nextQuote
    return quote
end
function store:QuotePrice(id) return id == quote and 120 or 0 end
function store:DiscardQuote(id)
    assert(id ~= nil)
    if id == quote then quote = nil end
end
function store:Checkout(id, adapter)
    assert(id == quote and balance >= 120 and adapter == effects)
    balance, quote, order, status = balance - 120, nil, order + 1, adapter.unknown and 9 or 3
    return status == 3
end
function store:OrderCount() return order end
function store:DeliveryStatus() return status end
function store:OrderLabel() return "kov.fixture/sample" end
function store:Collect(index, adapter)
    assert(index == 0 and status == 4 and adapter == effects)
    status = 5
    return true
end

Game = {
    GetPlayer = function() return true end,
    GetScriptableSystemsContainer = function()
        return {Get = function(_, name)
            if name == "KOV.Core.KOVOrderStore" then return store end
            assert(name == "KOV.DevCheckout.KOVDevCheckoutSystem")
            return dev
        end}
    end
}
CName = {new = function(name) return name end}
function registerForEvent(name, action) events[name] = action end
ImGui = {
    Begin = function() return true end,
    End = function() end,
    Text = function(text) messages[text] = true end,
    TextWrapped = function(text) messages[text] = true end,
    Button = function(label)
        if click == label then click = nil; return true end
        return false
    end,
    SameLine = function() end,
    Separator = function() end
}
dofile("tests/dev-checkout/game-root/bin/x64/plugins/cyber_engine_tweaks/mods/KOVDevCheckout/init.lua")

local function frame(button)
    messages, click = {}, button
    events.onDraw()
    if button then assert(click == nil, button) end
end

balance, order = 500, 0
events.onOverlayOpen()
frame("Quote Sample##kov.fixture/sample")
assert(messages["Sample / Tier 5 | 120 test credits"])
frame("Confirm sandbox purchase")
assert(balance == 380 and quote == nil and order == 1)
assert(messages["#1 kov.fixture/sample | In transit"])
status = 4
frame("Collect test parcel##0")
assert(status == 5)
frame()
assert(messages["#1 kov.fixture/sample | Collected"])
frame("Quote Sample##kov.fixture/sample")
events.onOverlayClose()
assert(quote == nil)

events.onOverlayOpen()
frame("Quote Sample##kov.fixture/sample")
frame("Next charge: normal")
frame("Confirm sandbox purchase")
assert(order == 2 and status == 9 and effects.unknown == false)
assert(messages["#2 kov.fixture/sample | Recovery required"])
print("Development UI routed checkout, collection and recovery to the Core service")
