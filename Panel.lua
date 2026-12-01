local _, SkillMint = ...

local UI = SkillMint.UI

local ROW_HEIGHT = 22
local ROW_POOL = 24
local MAX_COLUMNS = 7

local Panel = {}
SkillMint.Panel = Panel

local panel
local rows = {}
local headers = {}
local activeTab
local tabList = {}
local tabButtons = {}
local refreshQueued
local settingSlider
local slider
local scroll
local titleText
local hintText
local emptyText
local tableHeader
local scanButton
local dismissed = false
local openFilterMenu
local mySkillOnly = true
local fromBox
local toBox
local skillWidgets = {}
local HookProfessionFrame

function UI.AddTab(tab)
	UI.tabs[tab.key] = tab
	tabList[#tabList + 1] = tab
	table.sort(tabList, function(a, b)
		return a.order < b.order
	end)
	if tab.order == 1 then
		activeTab = tab
	end
end

function UI.MySkillOnly()
	return mySkillOnly
end

-- The My skill, From and To controls, shared by Recipes and Merchant.
function UI.PassesSkillFilter(required)
	local skill = SkillMint.Recipes.GetSkillLevel()
	local from = fromBox and tonumber(fromBox:GetText() or "")
	local to = toBox and tonumber(toBox:GetText() or "")
	if mySkillOnly and required and skill and required > skill then
		return false
	end
	if from and (not required or required < from) then
		return false
	end
	if to and (not required or required > to) then
		return false
	end
	return true
end

local function ColumnX(index, columns)
	local x = 8
	for i = 1, index - 1 do
		x = x + columns[i].width
	end
	return x
end

local function VisibleCount()
	local height = scroll:GetHeight() or 0
	if height < ROW_HEIGHT then
		return 8
	end
	return math.min(ROW_POOL, math.max(1, math.floor(height / ROW_HEIGHT)))
end

local function ShowIf(widget, on)
	if on then
		widget:Show()
	else
		widget:Hide()
	end
end

local function Paint()
	if not panel then
		return
	end
	local state = UI.state
	local visible = UI.visible
	local shown = VisibleCount()
	local maxOffset = math.max(0, #visible - shown)
	state.offset = math.max(0, math.min(state.offset, maxOffset))
	settingSlider = true
	slider:SetMinMaxValues(0, maxOffset)
	slider:SetValue(state.offset)
	ShowIf(slider, maxOffset > 0 and not activeTab.page)
	settingSlider = false
	local columns = activeTab.columns or {}
	for index = 1, #rows do
		local row = rows[index]
		local entry = visible[state.offset + index]
		if index <= shown and entry then
			row.entry = entry
			row:Show()
			if (state.offset + index) % 2 == 0 then
				row.stripe:SetVertexColor(0.14, 0.12, 0.09, 1)
			else
				row.stripe:SetVertexColor(0.07, 0.06, 0.05, 1)
			end
			for cellIndex = 1, MAX_COLUMNS do
				local cell = row.cells[cellIndex]
				local column = columns[cellIndex]
				cell:ClearAllPoints()
				if column then
					cell:SetPoint("LEFT", row, "LEFT", ColumnX(cellIndex, columns), 0)
					cell:SetWidth(column.width - 6)
					cell:SetJustifyH(column.justify or (cellIndex == 1 and "LEFT" or "RIGHT"))
					cell:SetText(entry.values[cellIndex] or "")
					cell:Show()
				else
					cell:SetText("")
					cell:Hide()
				end
			end
			local icon = entry.texture or UI.ItemIcon(entry.itemID)
			if icon then
				local name = row.cells[1]
				row.icon:SetTexture(icon)
				row.icon:Show()
				name:ClearAllPoints()
				name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
				name:SetWidth((columns[1] and columns[1].width or 150) - 28)
			else
				row.icon:Hide()
			end
			row.cells[1]:SetAlpha(entry.alpha or 1)
			ShowIf(row.highlight, entry.id ~= nil and entry.id == state.selected)
		else
			row.entry = nil
			row:Hide()
		end
	end
end

local function UpdateHeaders()
	local columns = activeTab.columns or {}
	for i = 1, MAX_COLUMNS do
		local header = headers[i]
		local column = columns[i]
		if column then
			header.column = column
			header:ClearAllPoints()
			header:SetPoint("LEFT", tableHeader, "LEFT", ColumnX(i, columns), 0)
			header:SetWidth(column.width - 4)
			local text = column.label
			if activeTab.sortKey == column.key then
				text = text .. (activeTab.sortAsc and " |TInterface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up:10:10:0:0|t" or " |TInterface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up:10:10:0:0|t")
			end
			header:SetText(text)
			local font = header.GetFontString and header:GetFontString()
			if font then
				font:SetAllPoints()
				font:SetJustifyH(column.justify or (i == 1 and "LEFT" or "RIGHT"))
			end
			header:Show()
		else
			header:Hide()
		end
	end
end

local function CloseMenu()
	if openFilterMenu then
		openFilterMenu:Hide()
		openFilterMenu = nil
	end
end

local function ProgressText()
	local done, total = SkillMint.Prices.GetScanProgress()
	if done and total then
		if SkillMint.Prices.IsScanPaused() then
			return string.format("Scan paused %d/%d. Open the auction house to continue.", done, total)
		end
		return string.format("Scanning auction house %d/%d", done, total)
	end
	return nil
end

local function ApplyTabChrome()
	for i = 1, #tabList do
		local tab = tabList[i]
		for _, widget in ipairs(tab.widgets or {}) do
			ShowIf(widget, tab == activeTab)
		end
	end
	local skillFilter = activeTab.key == "recipes" or activeTab.key == "merchant"
	for i = 1, #skillWidgets do
		ShowIf(skillWidgets[i], skillFilter)
	end
	local isPage = activeTab.page and true or false
	ShowIf(scroll, not isPage)
	ShowIf(tableHeader, not isPage)
	if isPage then
		slider:Hide()
	end
	scanButton:ClearAllPoints()
	scanButton:SetPoint("TOPRIGHT", activeTab.scanRight or -16, -70)
	if SkillMint.Prices.IsScanActive() then
		scanButton:SetText("Cancel scan")
	else
		scanButton:SetText(activeTab.scanLabel or "")
	end
	ShowIf(scanButton, activeTab.scan ~= nil)
	if panel.realTabs and PanelTemplates_SetTab then
		pcall(PanelTemplates_SetTab, panel, activeTab.order)
	else
		for key, button in pairs(tabButtons) do
			if key == activeTab.key then
				button:LockHighlight()
			else
				button:UnlockHighlight()
			end
		end
	end
end

local function RefreshNow()
	if not panel or not panel:IsShown() then
		return
	end
	ApplyTabChrome()
	local ready = SkillMint.Recipes.IsReady()
	local profession = ready and SkillMint.Recipes.GetProfessionLabel()
	if activeTab.page or not profession then
		titleText:SetText("SkillMint")
	else
		titleText:SetText("SkillMint — " .. profession)
	end
	local list, hint, emptyMessage
	local needsProfession = not activeTab.page and activeTab.needsProfession ~= false
	if needsProfession and not ready then
		hint = "Open a profession."
		emptyMessage = hint
		list = {}
	else
		list, hint, emptyMessage = activeTab.update(panel)
	end
	UI.visible = list or {}
	if activeTab.sortKey then
		UI.Sort(UI.visible, activeTab.sortKey, activeTab.sortAsc)
	end
	hintText:SetText((not activeTab.page and ProgressText()) or hint or "")
	if not activeTab.page and #UI.visible == 0 then
		emptyText:SetText(emptyMessage or "")
		emptyText:Show()
	else
		emptyText:Hide()
	end
	if activeTab.select and not UI.state.selected and UI.visible[1] then
		UI.state.selected = UI.visible[1].id
	end
	UpdateHeaders()
	Paint()
end

local function RequestRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	local delay = SkillMint.Prices.IsScanActive() and 0.75 or 0.1
	if C_Timer and C_Timer.After then
		C_Timer.After(delay, function()
			refreshQueued = false
			RefreshNow()
		end)
	else
		refreshQueued = false
		RefreshNow()
	end
end

UI.Refresh = RequestRefresh

local function Changed()
	UI.state.offset = 0
	RequestRefresh()
end

-- A checkbox with its caption in check.caption. captionLeft puts the caption before the box.
function UI.Check(parent, text, onChange, captionLeft)
	local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	check:SetSize(24, 24)
	check:SetChecked(false)
	check:SetScript("OnClick", function(self)
		onChange(self:GetChecked() and true or false)
		Changed()
	end)
	check.caption = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	if captionLeft then
		check.caption:SetPoint("RIGHT", check, "LEFT", -2, 0)
	else
		check.caption:SetPoint("LEFT", check, "RIGHT", 0, 0)
	end
	check.caption:SetText(text)
	return check
end

function UI.EditBox(parent, width, height)
	local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	box:SetSize(width, height)
	box:SetAutoFocus(false)
	box:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	box:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	return box
end

function UI.FilterMenu(width, title, choices, getValue, setValue)
	local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	local menu = CreateFrame("Frame", nil, panel, "BackdropTemplate")
	menu:SetFrameStrata("DIALOG")
	menu:SetFrameLevel(200)
	menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -2)
	menu:SetWidth(width)
	menu:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true,
		tileSize = 8,
		edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	})
	menu:SetBackdropColor(0.08, 0.06, 0.04, 1)
	menu:EnableMouse(true)
	menu:Hide()
	local function RefreshText()
		local current = getValue()
		local label = title
		for i = 1, #choices do
			if choices[i].value == current then
				label = title .. ": " .. choices[i].label
			end
		end
		button:SetText(label)
	end
	local rows = {}
	for i = 1, #choices do
		local choice = choices[i]
		local row = CreateFrame("Button", nil, menu)
		row:SetHeight(18)
		row:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 18)
		row:SetPoint("TOPRIGHT", -6, -6 - (i - 1) * 18)
		row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.text:SetAllPoints()
		row.text:SetJustifyH("LEFT")
		row.text:SetText(choice.label)
		row:SetScript("OnClick", function()
			setValue(choice.value)
			menu:Hide()
			if openFilterMenu == menu then
				openFilterMenu = nil
			end
			RefreshText()
			Changed()
		end)
		row:SetScript("OnEnter", function()
			row.text:SetTextColor(1, 0.82, 0)
		end)
		row:SetScript("OnLeave", function()
			if choice.value == getValue() then
				row.text:SetTextColor(1, 0.82, 0)
			else
				row.text:SetTextColor(1, 1, 1)
			end
		end)
		rows[i] = row
	end
	menu:SetHeight(12 + #choices * 18)
	button:SetScript("OnClick", function()
		if menu:IsShown() then
			menu:Hide()
			openFilterMenu = nil
			return
		end
		if openFilterMenu and openFilterMenu ~= menu then
			openFilterMenu:Hide()
		end
		local current = getValue()
		for i = 1, #choices do
			if choices[i].value == current then
				rows[i].text:SetTextColor(1, 0.82, 0)
			else
				rows[i].text:SetTextColor(1, 1, 1)
			end
		end
		menu:Show()
		openFilterMenu = menu
	end)
	button:SetScript("OnHide", function()
		menu:Hide()
		if openFilterMenu == menu then
			openFilterMenu = nil
		end
	end)
	RefreshText()
	return button
end

local function BuildFrame()
	panel = CreateFrame("Frame", "SkillMintFrame", UIParent, "BackdropTemplate")
	panel:SetSize(740, 460)
	panel:SetFrameStrata("HIGH")
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	if panel.SetPropagateMouseClicks then
		panel:SetPropagateMouseClicks(false)
	end
	panel:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true,
		tileSize = 8,
		edgeSize = 32,
		insets = { left = 11, right = 12, top = 12, bottom = 11 },
	})
	panel:SetBackdropColor(0.04, 0.03, 0.02, 1)
	panel:SetBackdropBorderColor(0.7, 0.6, 0.35, 1)
	panel:Hide()

	titleText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	titleText:SetPoint("TOPLEFT", 18, -14)
	titleText:SetPoint("RIGHT", panel, "RIGHT", -36, 0)
	titleText:SetJustifyH("LEFT")
	titleText:SetWordWrap(false)
	titleText:SetText("SkillMint")

	local closeButton = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	closeButton:SetPoint("TOPRIGHT", 2, 2)
	closeButton:SetScript("OnClick", function()
		dismissed = true
		panel:Hide()
	end)
end
local function SelectTab(tab)
	CloseMenu()
	activeTab = tab
	UI.state.offset = 0
	UI.visible = {}
	if tab.opened then
		tab.opened()
	end
	RequestRefresh()
end

local function BuildTabs()
	panel.realTabs = true
	panel.numTabs = #tabList
	local previous
	for index, tab in ipairs(tabList) do
		local ok, button = pcall(CreateFrame, "Button", "SkillMintFrameTab" .. index, panel, "PanelTabButtonTemplate")
		local templated = ok and button
		if not templated then
			button = CreateFrame("Button", "SkillMintFrameTab" .. index, panel, "UIPanelButtonTemplate")
			button:SetSize(84, 22)
			panel.realTabs = false
		end
		button:SetID(index)
		button:SetText(tab.label)
		if templated and PanelTemplates_TabResize then
			pcall(PanelTemplates_TabResize, button, 8)
		end
		button:ClearAllPoints()
		if previous then
			button:SetPoint("LEFT", previous, "RIGHT", 0, 0)
		else
			button:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -34)
		end
		button:SetScript("OnClick", function()
			SelectTab(tab)
		end)
		previous = button
		tabButtons[tab.key] = button
	end
	if panel.realTabs and PanelTemplates_SetNumTabs then
		PanelTemplates_SetNumTabs(panel, #tabList)
	end
end

local function BuildSkillFilter()
	local check = UI.Check(panel, "My skill", function(on)
		mySkillOnly = on
	end)
	check:SetPoint("TOPLEFT", 8, -68)
	check:SetChecked(true)
	local function NumberBox(anchor, x, text, gap)
		local box = UI.EditBox(panel, 40, 18)
		box:SetPoint("LEFT", anchor, "RIGHT", x, 0)
		box:SetNumeric(true)
		box:SetMaxLetters(3)
		box:SetScript("OnTextChanged", Changed)
		local label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		label:SetPoint("RIGHT", box, "LEFT", gap, 0)
		label:SetText(text)
		return box, label
	end
	local fromLabel, toLabel
	fromBox, fromLabel = NumberBox(check.caption, 52, "From", -8)
	toBox, toLabel = NumberBox(fromBox, 40, "To", -6)
	skillWidgets = { check, check.caption, fromBox, toBox, fromLabel, toLabel }
end

local function BuildControls()
	scanButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	scanButton:SetSize(120, 22)
	scanButton:SetPoint("TOPRIGHT", -16, -70)
	scanButton:SetScript("OnClick", function()
		if SkillMint.Prices.IsScanActive() then
			SkillMint.Prices.CancelScan()
			RequestRefresh()
		elseif not SkillMint.Prices.IsAuctionHouseOpen() then
			SkillMint.Print("Open the auction house, then scan.")
		elseif activeTab.scan then
			activeTab.scan()
		end
	end)
	BuildSkillFilter()
	for i = 1, #tabList do
		local tab = tabList[i]
		if tab.build then
			tab.widgets = tab.build(panel, scanButton)
		end
	end
	hintText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	hintText:SetPoint("TOPLEFT", 18, -98)
	hintText:SetPoint("RIGHT", panel, "RIGHT", -18, 0)
	hintText:SetJustifyH("LEFT")
	hintText:SetTextColor(1, 0.55, 0.2)
	hintText:SetText("")
end

local function ShowTooltip(owner, entry)
	if not entry or not activeTab.tooltip then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	-- A tab returns false when the row has nothing to show.
	if activeTab.tooltip(entry) == false then
		GameTooltip:Hide()
	else
		GameTooltip:Show()
	end
end

local function BuildTable()
	local header = CreateFrame("Frame", nil, panel)
	header:SetPoint("TOPLEFT", 16, -116)
	header:SetPoint("TOPRIGHT", -28, -116)
	header:SetHeight(20)
	local headerBg = header:CreateTexture(nil, "BACKGROUND")
	headerBg:SetAllPoints()
	headerBg:SetTexture("Interface\\Buttons\\WHITE8X8")
	headerBg:SetVertexColor(0.18, 0.14, 0.08, 1)
	tableHeader = header
	for i = 1, MAX_COLUMNS do
		local button = CreateFrame("Button", nil, header)
		button:SetHeight(18)
		button:SetNormalFontObject(GameFontNormalSmall)
		button:SetHighlightFontObject(GameFontHighlightSmall)
		button:SetScript("OnClick", function(self)
			local column = self.column
			if not column or column.nosort then
				return
			end
			if activeTab.sortKey == column.key then
				activeTab.sortAsc = not activeTab.sortAsc
			else
				activeTab.sortKey = column.key
				activeTab.sortAsc = column.firstAsc and true or false
			end
			Changed()
		end)
		button:Hide()
		headers[i] = button
	end

	scroll = CreateFrame("Frame", nil, panel)
	scroll:SetPoint("TOPLEFT", 16, -138)
	scroll:SetPoint("BOTTOMRIGHT", -28, 16)
	scroll:EnableMouse(true)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, delta)
		local step = delta > 0 and -3 or 3
		UI.state.offset = UI.state.offset + step
		Paint()
	end)

	slider = CreateFrame("Slider", nil, panel)
	slider:SetOrientation("VERTICAL")
	slider:SetWidth(12)
	slider:SetPoint("TOPRIGHT", -14, -138)
	slider:SetPoint("BOTTOMRIGHT", -14, 16)
	slider:SetValueStep(1)
	if slider.SetObeyStepOnDrag then
		slider:SetObeyStepOnDrag(true)
	end
	slider:SetMinMaxValues(0, 0)
	slider:SetValue(0)
	local thumb = slider:CreateTexture(nil, "OVERLAY")
	thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
	thumb:SetVertexColor(0.75, 0.75, 0.75, 0.9)
	thumb:SetSize(12, 28)
	slider:SetThumbTexture(thumb)
	slider:SetScript("OnValueChanged", function(_, value)
		if settingSlider then
			return
		end
		UI.state.offset = math.floor(value + 0.5)
		Paint()
	end)

	emptyText = scroll:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	emptyText:SetPoint("CENTER")
	emptyText:SetText("Open a profession.")
	emptyText:Hide()

	for index = 1, ROW_POOL do
		local row = CreateFrame("Button", nil, scroll)
		row:SetHeight(ROW_HEIGHT)
		row:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, -((index - 1) * ROW_HEIGHT))
		row:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, -((index - 1) * ROW_HEIGHT))
		row.stripe = row:CreateTexture(nil, "BACKGROUND", nil, -8)
		row.stripe:SetAllPoints()
		row.stripe:SetTexture("Interface\\Buttons\\WHITE8X8")
		row.stripe:SetVertexColor(0.07, 0.06, 0.05, 1)
		row.highlight = row:CreateTexture(nil, "BACKGROUND")
		row.highlight:SetAllPoints()
		row.highlight:SetTexture("Interface\\Buttons\\WHITE8X8")
		row.highlight:SetVertexColor(1, 0.82, 0.3, 0.18)
		row.highlight:Hide()
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(16, 16)
		row.icon:SetPoint("LEFT", 4, 0)
		row.cells = {}
		for cellIndex = 1, MAX_COLUMNS do
			local cell = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			cell:SetWordWrap(false)
			row.cells[cellIndex] = cell
		end
		row:SetScript("OnClick", function(self)
			if not self.entry then
				return
			end
			UI.state.selected = self.entry.id
			if activeTab.select then
				activeTab.select()
			end
			Paint()
		end)
		row:SetScript("OnEnter", function(self)
			ShowTooltip(self, self.entry)
		end)
		row:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)
		row:Hide()
		rows[index] = row
	end

end

local function EnsurePanel()
	if panel then
		return
	end
	BuildFrame()
	BuildTabs()
	BuildControls()
	BuildTable()
	-- Show only the first tab's controls before the first refresh.
	ApplyTabChrome()
end

local function Anchor()
	panel:ClearAllPoints()
	local frame = ProfessionsFrame
	if frame and frame:IsShown() then
		local screenWidth = GetScreenWidth and GetScreenWidth() or 0
		local right = frame:GetRight()
		local left = frame:GetLeft()
		local width = panel:GetWidth() or 620
		local roomRight = (right and screenWidth > 0) and (screenWidth - right) or width
		local roomLeft = left or 0
		if roomRight >= width + 24 or roomRight >= roomLeft then
			panel:SetPoint("TOPLEFT", frame, "TOPRIGHT", 64, 0)
		else
			panel:SetPoint("TOPRIGHT", frame, "TOPLEFT", -64, 0)
		end
		local height = frame:GetHeight()
		if height and height > 240 then
			panel:SetHeight(height)
		end
		if frame.GetFrameLevel then
			panel:SetFrameLevel(frame:GetFrameLevel() + 20)
		end
	else
		panel:SetPoint("CENTER", UIParent, "CENTER", 280, 0)
		panel:SetHeight(460)
	end
end

local function LoadProfessions()
	if C_AddOns and C_AddOns.LoadAddOn then
		C_AddOns.LoadAddOn("Blizzard_Professions")
	elseif LoadAddOn then
		LoadAddOn("Blizzard_Professions")
	end
end

local function ShowPanel()
	if dismissed then
		return
	end
	LoadProfessions()
	HookProfessionFrame()
	EnsurePanel()
	panel:Show()
	Anchor()
	RequestRefresh()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			if panel:IsShown() then
				HookProfessionFrame()
				Anchor()
				RequestRefresh()
			end
		end)
	end
end

function Panel.Toggle()
	EnsurePanel()
	if panel:IsShown() then
		dismissed = true
		panel:Hide()
		return
	end
	dismissed = false
	ShowPanel()
end

function Panel.Refresh()
	RequestRefresh()
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("TRADE_SKILL_SHOW")
watcher:RegisterEvent("TRADE_SKILL_CLOSE")
watcher:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
watcher:RegisterEvent("BAG_UPDATE_DELAYED")
watcher:RegisterEvent("GET_ITEM_INFO_RECEIVED")
watcher:SetScript("OnEvent", function(_, event)
	if event == "TRADE_SKILL_SHOW" then
		ShowPanel()
		return
	end
	if event == "TRADE_SKILL_CLOSE" then
		dismissed = false
		if panel then
			panel:Hide()
		end
		return
	end
	if panel and panel:IsShown() then
		RequestRefresh()
	end
end)

local function EnsureOpenButton()
	local frame = ProfessionsFrame
	if not frame or frame.skillMintButton then
		return
	end
	local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	button:SetSize(88, 22)
	button:SetPoint("TOPLEFT", frame, "TOPLEFT", 58, -6)
	button:SetText("SkillMint")
	button:SetFrameStrata("HIGH")
	if frame.GetFrameLevel then
		button:SetFrameLevel(frame:GetFrameLevel() + 30)
	end
	button:SetScript("OnClick", function()
		Panel.Toggle()
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("SkillMint", 1, 1, 1)
		GameTooltip:AddLine("Show or hide the panel. /skillmint does the same.", 1, 0.82, 0, true)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	frame.skillMintButton = button
end

HookProfessionFrame = function()
	if not ProfessionsFrame then
		return
	end
	EnsureOpenButton()
	if ProfessionsFrame.skillMintHooked then
		return
	end
	ProfessionsFrame.skillMintHooked = true
	ProfessionsFrame:HookScript("OnShow", function()
		EnsureOpenButton()
		ShowPanel()
	end)
	ProfessionsFrame:HookScript("OnHide", function()
		dismissed = false
		if panel then
			panel:Hide()
		end
	end)
end

SkillMint.RegisterUpdate(RequestRefresh)
