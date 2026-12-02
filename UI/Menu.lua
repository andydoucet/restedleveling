-- Rested Leveling: the small right-click menu on a character (a roster row, the hero card): "Ignore <Name>" or
-- "Stop ignoring <Name>", then "Open details". Our own frame, in the alert menu's style: no UIDropDownMenu or
-- EasyMenu (Forever's are shared Blizzard code, and an addon opening them can taint), nothing of Blizzard's touched.
-- It opens at the pointer and closes on a choice, on Esc, when the main window closes, or 2 s after the pointer
-- leaves it.

local _, ns = ...
local St, Wg, U = ns.Style, ns.Widgets, ns.Util
local Mn = {}
ns.Menu = Mn

Mn.ITEM_H, Mn.PAD, Mn.LINGER = 26, 6, 2

-- The choices for a character, in order: { label, fn, quiet }.
function Mn.Items(key)
	local c = ns.DB().chars[key]
	local name = (c and c.full) or "this character"
	local ignored = ns.IsIgnored(key)
	return {
		{ (ignored and "Stop ignoring %s" or "Ignore %s"):format(name), function() ns.SetIgnored(key, not ignored) end },
		{ "Open details", function() if ns.ShowDetail then ns.ShowDetail(key) end end },
	}
end

function Mn.Create()
	if Mn.frame then return Mn.frame end
	St.Ensure()
	local m = CreateFrame("Frame", "RestedLevelingCharMenu", UIParent, "BackdropTemplate")
	m:SetFrameStrata("FULLSCREEN_DIALOG")
	m:SetClampedToScreen(true)
	m:EnableMouse(true)   -- a click on its padding is not a click on the row under it
	St.Panel(m, "tooltip")
	m.items = {}
	for i = 1, 2 do
		local b = CreateFrame("Button", nil, m)
		b:SetHeight(Mn.ITEM_H)
		b:SetPoint("TOPLEFT", Mn.PAD, -Mn.PAD - (i - 1) * Mn.ITEM_H)
		b:SetPoint("RIGHT", -Mn.PAD, 0)
		-- The hover face sits UNDER the label: the HIGHLIGHT layer draws above OVERLAY text, and an opaque face there
		-- hid the words on mouseover. Shown by OnEnter / OnLeave instead.
		b.hl = b:CreateTexture(nil, "BACKGROUND")
		b.hl:SetAllPoints()
		St.Paint(b.hl, "sw_btn_hi")
		b.hl:Hide()
		b:SetScript("OnEnter", function(self) self.hl:Show() end)
		b:SetScript("OnLeave", function(self) self.hl:Hide() end)
		b.text = Wg.Text(b, "body", nil, 13)
		b.text:SetPoint("LEFT", 10, 0)
		St.Color(b.text, St.CREAM)
		b:SetScript("OnClick", function(self)
			self.hl:Hide()
			m:Hide()
			if self.fn then self.fn() end
		end)
		m.items[i] = b
	end
	m:SetScript("OnUpdate", function(self, elapsed)
		if self:IsMouseOver() then self.away = 0 return end
		self.away = (self.away or 0) + elapsed
		if self.away > Mn.LINGER then self:Hide() end
	end)
	tinsert(UISpecialFrames, "RestedLevelingCharMenu")   -- Esc closes it first
	Mn.frame = m
	m:Hide()
	return m
end

-- Open the menu for `key`, at the pointer (or by `owner` when the pointer can't be read).
function Mn.Open(owner, key)
	if not key or not ns.DB().chars[key] then return end
	GameTooltip:Hide()
	local m = Mn.Create()
	m.key, m.away = key, 0
	local w = 0
	for i, item in ipairs(Mn.Items(key)) do
		local b = m.items[i]
		b.text:SetText(item[1])
		b.fn = item[2]
		w = math.max(w, b.text:GetStringWidth())
	end
	m:SetSize(math.max(150, w + 20 + Mn.PAD * 2), #m.items * Mn.ITEM_H + Mn.PAD * 2)
	m:ClearAllPoints()
	local x, y = U.Call(GetCursorPosition)
	local s = UIParent:GetEffectiveScale()
	if x and y and (x > 0 or y > 0) then
		m:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - 4, y / s + 4)   -- under the pointer, its first item at hand
	else
		m:SetPoint("TOPLEFT", owner, "TOPLEFT", 120, -20)
	end
	m:Show()
	if m.Raise then m:Raise() end
	return m
end

function Mn.Hide() if Mn.frame then Mn.frame:Hide() end end
