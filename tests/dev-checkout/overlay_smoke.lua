-- Run from the repository root with Lua 5.4. CET and the game system are stubbed.
local events, messages = {}, {}
local click, balance, quote, order, status
local system = {}

function system:Credits() return balance end
function system:ProductCount() return 1 end
function system:ProductKey() return "kov.fixture/sample" end
function system:ProductName() return "Sample" end
function system:PrepareQuote(key, tier)
    assert(key == "kov.fixture/sample" and tier == 0)
    quote = 120
    return quote
end
function system:QuotedPrice() return quote end
function system:ClearQuote() quote = 0 end
function system:Checkout()
    assert(quote == 120 and balance >= quote)
    balance, quote, order, status = balance - quote, 0, 1, 0
    return true
end
function system:ParcelCount() return order end
function system:ParcelStatus() return status end
function system:ParcelLabel() return "kov.fixture/sample" end
function system:Collect(index)
    assert(index == 0 and status == 1)
    status = 2
    return true
end

Game = {
    GetPlayer = function() return true end,
    GetScriptableSystemsContainer = function()
        return {Get = function(_, name)
            assert(name == "KOV.DevCheckout.KOVDevCheckoutSystem")
            return system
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

balance, quote, order = 500, 0, 0
events.onOverlayOpen()
frame("Quote Sample##kov.fixture/sample")
assert(messages["Sample / Tier 5 | 120 test credits"])
frame("Confirm sandbox purchase")
assert(balance == 380 and quote == 0 and order == 1)
assert(messages["#1 kov.fixture/sample | In transit"])
status = 1
frame("Collect test parcel##0")
assert(status == 2)
frame()
assert(messages["#1 kov.fixture/sample | Collected"])
frame("Quote Sample##kov.fixture/sample")
events.onOverlayClose()
assert(quote == 0)
print("Development overlay checkout and collection passed")
