local _, SkillMint = ...

local UI = SkillMint.UI

local PAGE_URL = "https://github.com/ironkovacs/SkillMint"

local infoScroll
local infoChild
local infoText
local infoSlider
local settingInfoSlider

local function InfoBody()
	local parts = {
		"|cffffd100SkillMint " .. SkillMint.VERSION .. "|r",
		"Gold per skill while a profession is still leveling.",
		" ",
	}
	local log = SkillMint.Changelog or {}
	for i = 1, #log do
		local entry = log[i]
		parts[#parts + 1] = "|cffffd100v" .. (entry.version or "") .. "|r"
		local lines = entry.lines or {}
		for n = 1, #lines do
			parts[#parts + 1] = "- " .. lines[n]
		end
		parts[#parts + 1] = " "
	end
	return table.concat(parts, "\n")
end

local function Layout(panel)
	if not infoScroll or not infoChild or not infoText then
		return
	end
	local width = infoScroll:GetWidth()
	if not width or width < 80 then
		width = (panel:GetWidth() or 740) - 48
	end
	infoChild:SetWidth(width)
	infoText:SetWidth(math.max(40, width - 8))
	infoText:SetText(InfoBody())
	local height = infoText:GetStringHeight()
	if not height or height < 20 then
		height = 20
	end
	infoChild:SetHeight(height + 12)
	local view = infoScroll:GetHeight() or 0
	local maxScroll = math.max(0, infoChild:GetHeight() - view)
	if infoSlider then
		settingInfoSlider = true
		infoSlider:SetMinMaxValues(0, math.max(maxScroll, 1))
		local current = infoScroll:GetVerticalScroll() or 0
		if current > maxScroll then
			current = maxScroll
			infoScroll:SetVerticalScroll(current)
		end
		infoSlider:SetValue(current)
		settingInfoSlider = false
		if maxScroll > 1 then
			infoSlider:Show()
		else
			infoSlider:Hide()
		end
	end
end

-- The game cannot open a browser, so the link is a text box that selects itself for copying.
local function BuildPageLink(panel)
	local message = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	message:SetPoint("TOPLEFT", 18, -118)
	message:SetText("Updates, bug reports and feedback are on the SkillMint GitHub page:")
	message:Hide()

	local link = UI.EditBox(panel, 300, 20)
	link:SetPoint("TOPLEFT", 24, -136)
	local function SelectLink(self)
		self:HighlightText()
	end
	link:SetScript("OnEditFocusGained", SelectLink)
	link:SetScript("OnMouseUp", SelectLink)
	link:SetScript("OnEditFocusLost", function(self)
		self:HighlightText(0, 0)
	end)
	link:SetScript("OnTextChanged", function(self)
		if self:GetText() ~= PAGE_URL then
			self:SetText(PAGE_URL)
			self:HighlightText()
		end
	end)
	link:SetText(PAGE_URL)
	link:SetCursorPosition(0)
	link:Hide()

	local help = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	help:SetPoint("LEFT", link, "RIGHT", 10, 0)
	help:SetText("Click the link, then press Ctrl+C to copy it.")
	help:Hide()

	return message, link, help
end

local function Build(panel)
	local message, link, help = BuildPageLink(panel)
	infoScroll = CreateFrame("ScrollFrame", nil, panel)
	infoScroll:SetPoint("TOPLEFT", 18, -168)
	infoScroll:SetPoint("BOTTOMRIGHT", -28, 16)
	infoScroll:EnableMouseWheel(true)
	infoScroll:Hide()
	infoChild = CreateFrame("Frame", nil, infoScroll)
	infoChild:SetSize(680, 40)
	infoScroll:SetScrollChild(infoChild)
	infoText = infoChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	infoText:SetPoint("TOPLEFT", 0, 0)
	infoText:SetJustifyH("LEFT")
	infoText:SetJustifyV("TOP")
	infoText:SetWordWrap(true)
	infoText:SetTextColor(0.95, 0.9, 0.75)
	infoScroll:SetScript("OnMouseWheel", function(self, delta)
		local maxScroll = math.max(0, infoChild:GetHeight() - (self:GetHeight() or 0))
		local nextScroll = (self:GetVerticalScroll() or 0) - (delta * 36)
		if nextScroll < 0 then
			nextScroll = 0
		elseif nextScroll > maxScroll then
			nextScroll = maxScroll
		end
		self:SetVerticalScroll(nextScroll)
		if infoSlider then
			settingInfoSlider = true
			infoSlider:SetValue(nextScroll)
			settingInfoSlider = false
		end
	end)

	infoSlider = CreateFrame("Slider", nil, panel)
	infoSlider:SetOrientation("VERTICAL")
	infoSlider:SetWidth(12)
	infoSlider:SetPoint("TOPRIGHT", -14, -168)
	infoSlider:SetPoint("BOTTOMRIGHT", -14, 16)
	infoSlider:SetValueStep(1)
	if infoSlider.SetObeyStepOnDrag then
		infoSlider:SetObeyStepOnDrag(true)
	end
	infoSlider:SetMinMaxValues(0, 1)
	infoSlider:SetValue(0)
	local infoThumb = infoSlider:CreateTexture(nil, "OVERLAY")
	infoThumb:SetTexture("Interface\\Buttons\\WHITE8X8")
	infoThumb:SetVertexColor(0.75, 0.75, 0.75, 0.9)
	infoThumb:SetSize(12, 28)
	infoSlider:SetThumbTexture(infoThumb)
	infoSlider:SetScript("OnValueChanged", function(_, value)
		if settingInfoSlider or not infoScroll then
			return
		end
		infoScroll:SetVerticalScroll(value or 0)
	end)
	infoSlider:Hide()
	return { message, link, help, infoScroll, infoSlider }
end

UI.AddTab({
	key = "info",
	label = "Info",
	order = 7,
	page = true,
	build = Build,
	opened = function()
		infoScroll:SetVerticalScroll(0)
	end,
	update = function(panel)
		Layout(panel)
		return nil, "Version and changelog."
	end,
})
