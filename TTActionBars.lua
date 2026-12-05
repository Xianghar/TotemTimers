if select(2,UnitClass("player")) ~= "SHAMAN" then return end

local L = LibStub("AceLocale-3.0"):GetLocale("TotemTimers")

TTActionBars = {}
TTActionBars.bars = {}
TTActionBars.numbars = 0
TTActionBars.__index = TTActionBars

local _G = getfenv()


-- withExtra: one more button after the last active one, not part of the menu's spells (self.extraButton, see
-- SetExtraButtonAnchor); its click does nothing by itself (no type), its owner sets it up
function TTActionBars:new(numbuttons, parent, secondanchor, directionanchor, bartype, withExtra)
	local self = {}
	setmetatable(self, TTActionBars)
	TTActionBars.numbars = TTActionBars.numbars + 1
	
    self.secondanchor = secondanchor
    self.parent = parent
    self.directionanchor = directionanchor
    self.numbuttons = numbuttons
    self.numspells = 0
    self.order = TTActionBars.numbars
    if self.order > 4 then self.order = 1 end

    
	self.buttons = {}
	for i=1,numbuttons + (withExtra and 1 or 0) do	
		local b = CreateFrame("Button", "TT_ActionButton"..TTActionBars.numbars..i, parent, "TTActionBarButtonTemplate")
        table.insert(self.buttons,b)
		b.icon = _G["TT_ActionButton"..TTActionBars.numbars..i.."Icon"]
		b.icon2 = _G["TT_ActionButton"..TTActionBars.numbars..i.."Icon2"]
        b.hotkey = _G["TT_ActionButton"..TTActionBars.numbars..i.."HotKey"]
        b.MiniIcons = {_G["TT_ActionButton"..TTActionBars.numbars..i.."MiniIcon1"],
                       _G["TT_ActionButton"..TTActionBars.numbars..i.."MiniIcon2"],
                       _G["TT_ActionButton"..TTActionBars.numbars..i.."MiniIcon3"],
                       _G["TT_ActionButton"..TTActionBars.numbars..i.."MiniIcon4"]}
        for i=1,4 do b.MiniIcons[i]:Hide() end
        b.name = b:CreateFontString()
        b.name:SetPoint("TOP", b, 0, -2)
        b.name:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")

        b.icons = {b.icon, b.icon2}
        b.cooldown = _G["TT_ActionButton"..TTActionBars.numbars..i.."Cooldown"]
		b.cooldown:SetSwipeColor(0, 0, 0)
        b.bar = self
        if secondanchor then b:SetAttribute("secondanchor", secondanchor) end
		b:Hide()
		b:ClearAllPoints()
		b:SetWidth(36)
		b:SetHeight(36)
        -- the template's icon mask is sized for a 45 px action button (larger than this one); like the timer
        -- buttons the icon is shown unmasked
        if b.IconMask then
            b.icon:RemoveMaskTexture(b.IconMask)
            b.IconMask:Hide()
        end

        if b.UpdateArrowShown then b:UpdateArrowShown() end
        local regions = {b:GetRegions()}
        for i, region in ipairs(regions) do
            if not region:GetName() and region:GetObjectType() == "Texture" then
                region:SetTexture(nil)
                region:Hide()
            end
        end

        --b:SetNormalTexture(nil)
        _G[b:GetName().."NormalTexture"]:SetTexture(nil)
        _G[b:GetName().."NormalTexture"]:SetAllPoints(b)
        b.icon:Show()

		b:SetAttribute("_childupdate-show", [[ if self:GetAttribute("alwaysshow") or self:GetAttribute("inactive") then return end
                                               if message then
                                                   self:Show()
                                               else
                                                   self:Hide()
                                               end ]])
		b:SetAttribute("_childupdate-toggle", [[if self:GetAttribute("alwaysshow") or self:GetAttribute("inactive") then return end
                                               if self:IsVisible() then
                                                   self:Hide()
                                               else
                                                   self:Show()
                                               end ]])


		b:SetAttribute("_onshow", [[if self:GetAttribute("alwaysshow") or self:GetAttribute("inactive") then return end
									local b = self:GetAttribute("binding")
                                    if b then
                                        self:SetBindingClick(true, b, self:GetName())
                                    end
                                    -- fallback to _onleave (a leave event may come while the cursor still counts as
                                    -- over the button: edges inclusive): the secure hover driver hides the button
                                    -- 0.3 s after the cursor left the timer button and the menu; it only counts once
                                    -- the cursor was inside, menus opened by the gamepad elsewhere stay
                                    local p = self:GetParent()
                                    self:RegisterAutoHide(0.3)
                                    self:AddToAutoHide(p)
                                    for i = 1, p:GetAttribute("ttmenubuttons") or 0 do
                                        local mb = p:GetFrameRef("ttmenubutton" .. i)
                                        if mb and not mb:GetAttribute("inactive") then self:AddToAutoHide(mb) end
                                    end
                                    control:CallMethod("OnShow")]])

        b:SetAttribute("_onhide", [[self:UnregisterAutoHide() self:ClearBindings() self:GetParent():SetAttribute("open", false)]])
        -- closes the menu unless the cursor is over the parent or one of its menu buttons; not IsUnderMouse(true):
        -- that also counts other protected children (the range dots' aura containers reach past the button)
        b:SetAttribute("_onleave", [[ local p = self:GetParent()
                                      local over = p:IsUnderMouse()
                                      if not over then
                                          for i = 1, p:GetAttribute("ttmenubuttons") or 0 do
                                              local mb = p:GetFrameRef("ttmenubutton" .. i)
                                              if mb and mb:IsVisible() and mb:IsUnderMouse() then over = true break end
                                          end
                                      end
                                      if not over then p:ChildUpdate("show", false) end ]])
        b:SetAttribute("_onenter", [[ self:GetParent():ChildUpdate("show", true) ]]) -- bugfix mists 5.5.4
        b.OnShow = function(self) end -- override if button should do additional stuff on show
        
		b:RegisterForClicks("AnyDown")
        b:SetAttribute("useOnKeyDown", 1)
		b:SetAttribute("*type1", "spell")
        b:SetAttribute("*type2", nil)

        XiTimers.HookTooltips(b)
		
        if bartype ~= "weapontimer" then
            b.tooltip = TotemTimers.Tooltips.Totem:new(b)
        else
            b.tooltip = TotemTimers.Tooltips.WeaponBar:new(b)
        end
		
        b:SetAttribute("_onattributechanged", [[ if name=="inactive" then
                                                     if not value and self:GetAttribute("alwaysshow") then
                                                         self:Show()
                                                     elseif value then
                                                         self:Hide()
                                                     end
                                                 elseif name=="alwaysshow" then
                                                     if value then
                                                         if not self:GetAttribute("inactive") then self:Show() end
                                                         local b = self:GetAttribute("binding")
                                                         if b then self:ClearBinding(b) end
                                                     else
                                                         self:Hide()
                                                     end
                                                  end                                                         
                                                  ]])                                                    
        -- dragging is only used by the totem menus: shift + drag picks the totem up (SetupTimers.lua)
        b:RegisterForDrag("LeftButton")
        -- the cooldown is only followed while the button is shown (SPELL_UPDATE_COOLDOWN comes with every cast),
        -- showing it reads the cooldown
        local function UpdateCooldown(self)
            local spell = self:GetAttribute("*spell1")
            if spell then
                local durObj = C_Spell.GetSpellCooldownDuration(spell)
                if durObj then self.cooldown:SetCooldownFromDurationObject(durObj) end
            end
        end
        b:SetScript("OnEvent", UpdateCooldown)
        b:HookScript("OnShow", function(self)
            self:RegisterEvent("SPELL_UPDATE_COOLDOWN")
            UpdateCooldown(self)
        end)
        b:HookScript("OnHide", function(self) self:UnregisterEvent("SPELL_UPDATE_COOLDOWN") end)
        if b:IsVisible() then b:RegisterEvent("SPELL_UPDATE_COOLDOWN") end
        if bartype ~= "weapontimer" then 
            -- a macro entry (ttmacro, multicast menu: the TT Cast macro) makes the parent cast the macro instead of
            -- a spell (*spell1 nil, the timers then have no multicast spell)
            parent:WrapScript(b, "OnClick", [[  if button ~= "LeftButton" then
                                                    local p = self:GetParent()
                                                    local macro = self:GetAttribute("ttmacro")
                                                    if self:GetAttribute("*spell1") then
                                                        if p:GetAttribute("ttmacro") then
                                                            p:SetAttribute("ttmacro", nil)
                                                            p:SetAttribute("*macro1", nil)
                                                        end
                                                        p:SetAttribute("*type1", "spell")
                                                        p:SetAttribute("*spell1", self:GetAttribute("*spell1"))
                                                    elseif macro then
                                                        p:SetAttribute("*type1", "macro")
                                                        p:SetAttribute("*macro1", macro)
                                                        p:SetAttribute("ttmacro", macro)
                                                        p:SetAttribute("*spell1", nil)
                                                    end
                                                end
                                                if not self:GetAttribute("alwaysshow") then
                                                    self:GetParent():ChildUpdate("show", false)
                                                end]])
        else
            parent:WrapScript(b, "OnClick", [[  if button ~= "LeftButton" then
                                                    if self:GetAttribute("*spell1") then
                                                        local b = 1
                                                        if IsShiftKeyDown() then
                                                            b = 2 
                                                            if self:GetParent():GetAttribute("OpenMenu") == "RightButton" then
                                                                b = 3
                                                            end
                                                        elseif IsAltKeyDown() then b = 4 end
                                                        if b == 1 then
                                                            self:GetParent():SetAttribute("doublespell1", nil)
                                                            self:GetParent():SetAttribute("doublespell2", nil)
                                                        end														
                                                        self:GetParent():SetAttribute("type"..b, "spell")
                                                        self:GetParent():SetAttribute("spell"..b, self:GetAttribute("*spell1"))
                                                    elseif not IsShiftKeyDown() then
                                                        self:GetParent():SetAttribute("doublespell1", self:GetAttribute("doublespell1"))
                                                        self:GetParent():SetAttribute("doublespell2", self:GetAttribute("doublespell2"))
                                                        self:GetParent():SetAttribute("type1", "macro")
                                                        self:GetParent():SetAttribute("ds",1)
                                                    end
                                                end
                                                if not self:GetAttribute("alwaysshow") then
                                                    self:GetParent():ChildUpdate("show", false)
                                                end]])
        end

	end

    -- scripts of the parent (one menu per parent), set once: a wrap per menu button would run once per button
    for i, b in ipairs(self.buttons) do
        parent:SetFrameRef("ttmenubutton" .. i, b)
    end
    parent:SetAttribute("ttmenubuttons", #self.buttons)

    parent:SetAttribute("_onenter", [[ if self:GetAttribute("OpenMenu") == "mouseover" then
                                              self:ChildUpdate("show", true)
                                          end ]])

    -- only the parent and its menu buttons count (see the menu buttons' _onleave)
    parent:SetAttribute("_onleave", [[
        local over = self:IsUnderMouse()
        if not over then
            for i = 1, self:GetAttribute("ttmenubuttons") or 0 do
                local mb = self:GetFrameRef("ttmenubutton" .. i)
                if mb and mb:IsVisible() and mb:IsUnderMouse() then over = true break end
            end
        end
        if not over then
            owner:ChildUpdate("show", false)
        end]])

    -- a menu opened by rightclick is closed by another rightclick (open: one of its buttons is shown; decided once,
    -- showing a button can show the others, e.g. the gamepad navigation)
    parent:WrapScript(parent, "OnClick", [[ if button == self:GetAttribute("OpenMenu") then
                                                   local show = true
                                                   if button == "RightButton" then
                                                       for i = 1, self:GetAttribute("ttmenubuttons") or 0 do
                                                           local mb = self:GetFrameRef("ttmenubutton" .. i)
                                                           if mb and mb:IsShown() and not mb:GetAttribute("alwaysshow") then
                                                               show = false
                                                               break
                                                           end
                                                       end
                                                   end
                                                   control:ChildUpdate("show", show)
                                               elseif button == "close" or button == "Button5" then
                                                   control:ChildUpdate("show", false)
                                               end
                                             ]])

	if withExtra then
        local extra = table.remove(self.buttons)
        extra:SetAttribute("*type1", nil)
        extra:SetAttribute("*type2", nil)
        self.extraButton = extra
    end
	table.insert(TTActionBars.bars, self)
	return self
end


function TTActionBars:SetInactive(nr)
    local button = self.buttons[nr]
	button:SetAttribute("inactive", true)
    button:SetAttribute("*spell1", nil)
    if button:GetAttribute("ttmacro") then
        button:SetAttribute("ttmacro", nil)
        button:SetAttribute("*macro1", nil)
        button:SetAttribute("*type1", "spell")
    end
	button:SetAttribute("doublespell1", nil)
    button:SetAttribute("doublespell2", nil)
    button.icon:SetTexture(nil)
    button.icon2:SetTexture(nil)
    TotemTimers.SetDoubleTexture(button)
    local f = button:GetScript("OnEvent")
    if f then f(button) end
end

function TTActionBars:ResetSpells()
	for i = 1,self.numbuttons do
        self:SetInactive(i)
    end
    self.numspells = 0
end


function TTActionBars:SetSpell(nr, spell, asname)
    if nr > self.numbuttons then return end
    local button = self.buttons[nr]
    local texture = "Interface\\Buttons\\UI-TotemBar"
	local _
    if type(spell)~="number" or spell~=0 then texture = C_Spell.GetSpellTexture(spell) end
    if type(spell)=="number" then button:SetAttribute("spellname", C_Spell.GetSpellName(spell)) end
	if asname and type(spell) == "number" then
		button:SetAttribute("spellid", spell)
		spell = TotemTimers.SpellNames[spell]		
	end
	button:SetAttribute("*spell1", spell)
    button:SetAttribute("*spell2", spell)    
	button:SetAttribute("inactive", false)
    button.icon:SetTexture(texture)
    local f = button:GetScript("OnEvent")
    if f then f(button) end
end


function TTActionBars:AddSpell(spell, asname)
    if self.numspells >= self.numbuttons then return end
    self.numspells = self.numspells + 1
    self:SetSpell(self.numspells, spell, asname)
end

function TTActionBars:SetSpells(spells, asnames)
    for i = 1, #spells do
        self:SetSpell(i,spells[i], asnames)
    end
    for i = #spells+1, self.numbuttons do
        self:SetInactive(i)
    end
    self.numspells = #spells
    self:SetExtraButtonAnchor()
end


-- an entry casting a macro (by name) on leftclick; a rightclick makes the parent cast it (OnClick wrap above)
function TTActionBars:AddMacro(macro, texture)
    if self.numspells >= self.numbuttons then return end
    self.numspells = self.numspells + 1
    local button = self.buttons[self.numspells]
    button:SetAttribute("*spell1", nil)
    button:SetAttribute("*spell2", nil)
    button:SetAttribute("*type1", "macro")
    button:SetAttribute("*macro1", macro)
    button:SetAttribute("ttmacro", macro)
    button:SetAttribute("inactive", false)
    button.icon:SetTexture(texture)
    local f = button:GetScript("OnEvent")
    if f then f(button) end
end

function TTActionBars:AddDoubleSpell(spell1,spell2)
    if self.numspells >= self.numbuttons then return end
    self.numspells = self.numspells+1
    local button = self.buttons[self.numspells]
	button:SetAttribute("doublespell1", C_Spell.GetSpellName(spell1))
    button:SetAttribute("doublespell2", C_Spell.GetSpellName(spell2))
	button:SetAttribute("inactive", false)
    button.icon:SetTexture((C_Spell.GetSpellTexture(spell1)))
    button.icon2:SetTexture((C_Spell.GetSpellTexture(spell2)))
    TotemTimers.SetDoubleTexture(button, true)
    local f = button:GetScript("OnEvent")
    if f then f(button) end
end

function TTActionBars:SetAlwaysVisible(av)
    self.alwaysvisible = av
    for i=1,self.numbuttons do
        self.buttons[i]:SetAttribute("alwaysshow", av)
    end
    if self.extraButton then self.extraButton:SetAttribute("alwaysshow", av) end
    if self.direction and self.parentdirection then self:SetDirection(self.direction, self.parentdirection) end
end

function TTActionBars:SetTooltip(tt)
    for i=1,self.numbuttons do
        self.buttons[i]:SetAttribute("tooltip", tt)
    end
    if self.extraButton then self.extraButton:SetAttribute("tooltip", tt) end
end


local CastButtonPositions = {
	["box"] = {
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"] = {"BOTTOM", "TOP", "LEFT", "RIGHT"}},
		{["left"] = {"BOTTOM", "TOP", "RIGHT", "LEFT"},["right"] = {"LEFT", "RIGHT", "LEFT", "RIGHT"}},
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"] = {"TOP", "BOTTOM", "LEFT", "RIGHT"}},
		{["left"] = {"TOP", "BOTTOM", "RIGHT", "LEFT"},["right"] = {"LEFT", "RIGHT", "LEFT", "RIGHT"}}
	},
	["horizontal"] = {
		{["up"] = {"BOTTOM", "TOP", "BOTTOM", "TOP"},["down"]={"TOP", "BOTTOM", "TOP", "BOTTOM"}},
		{["up"] = {"BOTTOM", "TOP", "BOTTOM", "TOP"},["down"]={"TOP", "BOTTOM", "TOP", "BOTTOM"}},
		{["up"] = {"BOTTOM", "TOP", "BOTTOM", "TOP"},["down"]={"TOP", "BOTTOM", "TOP", "BOTTOM"}},
		{["up"] = {"BOTTOM", "TOP", "BOTTOM", "TOP"},["down"]={"TOP", "BOTTOM", "TOP", "BOTTOM"}},
	},
	["vertical"] = {
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"]={"LEFT", "RIGHT", "LEFT", "RIGHT"}},
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"]={"LEFT", "RIGHT", "LEFT", "RIGHT"}},
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"]={"LEFT", "RIGHT", "LEFT", "RIGHT"}},
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"]={"LEFT", "RIGHT", "LEFT", "RIGHT"}},
	},
    ["free"] = {
 		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"]={"LEFT", "RIGHT", "LEFT", "RIGHT"},
		["up"] = {"BOTTOM", "TOP", "BOTTOM", "TOP"},["down"]={"TOP", "BOTTOM", "TOP", "BOTTOM"}},
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"]={"LEFT", "RIGHT", "LEFT", "RIGHT"},
		["up"] = {"BOTTOM", "TOP", "BOTTOM", "TOP"},["down"]={"TOP", "BOTTOM", "TOP", "BOTTOM"}},
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"]={"LEFT", "RIGHT", "LEFT", "RIGHT"},
		["up"] = {"BOTTOM", "TOP", "BOTTOM", "TOP"},["down"]={"TOP", "BOTTOM", "TOP", "BOTTOM"}},
		{["left"] = {"RIGHT", "LEFT", "RIGHT", "LEFT"},["right"]={"LEFT", "RIGHT", "LEFT", "RIGHT"},
		["up"] = {"BOTTOM", "TOP", "BOTTOM", "TOP"},["down"]={"TOP", "BOTTOM", "TOP", "BOTTOM"}},
   },
}

for i = 1,4 do
    CastButtonPositions.horizontal[i].left = CastButtonPositions.horizontal[i].up
    CastButtonPositions.horizontal[i].right = CastButtonPositions.horizontal[i].up
    CastButtonPositions.vertical[i].up = CastButtonPositions.vertical[i].right
    CastButtonPositions.vertical[i].down = CastButtonPositions.vertical[i].right
    CastButtonPositions.box[i].up = CastButtonPositions.box[i].right
    CastButtonPositions.box[i].down = CastButtonPositions.box[i].right
end



function TTActionBars:CalcDirection(dir, parentdir, freenotself)
    if dir == "auto" then
        local p,_,_,x,y = self.directionanchor:GetPoint()
        if parentdir == "free" and not freenotself then p,_,_,x,y = self.parent:GetPoint() end
        if not p then return "up" end
		if parentdir == "horizontal" then
            if ((p == "LEFT" or p == "RIGHT" or p == "CENTER") and y < 0)
              or (string.sub(p,1,6) == "BOTTOM") then
				dir = "up"
			else
				dir = "down"
			end
		else
			if ((p == "TOP" or p == "BOTTOM" or p == "CENTER") and x < 0)
              or (string.find(p,"LEFT")) then
				dir = "right"
			else
				dir = "left"
			end
		end
    end
    return dir
end

-- anchors the menu to another frame instead of its parent button, growing in direction dir (up, down, left, right),
-- nil restores the normal anchoring (used by GamePad.lua to show the menus at the Gamepad UI action bar).
-- Out of combat only, like SetDirection.
function TTActionBars:SetMenuAnchor(anchor, dir)
    self.menuAnchor = anchor
    self.menuAnchorDirection = dir
    if self.direction and self.parentdirection then self:SetDirection(self.direction, self.parentdirection) end
end

function TTActionBars:SetDirection(dir, parentdir, freenotself)
    self.direction = dir
    self.parentdirection = parentdir
    if self.menuAnchor then
        -- a column (up/down) or row (left/right) of buttons starting at the menu anchor
        dir = self.menuAnchorDirection or "up"
        parentdir = (dir == "up" or dir == "down") and "horizontal" or "vertical"
    elseif self.alwaysvisible then
        parentdir = "free"
        if dir == "auto" then dir = "right" end
    else
        dir = self:CalcDirection(dir, parentdir, freenotself)
    end
    self.actualDirection = dir
    -- read by the gamepad menu navigation (GamePad.lua) in combat
    self.parent:SetAttribute("ttMenuDirection", dir)
    local x = 0
    local y = 0
    if self.alwaysvisible and not self.menuAnchor then
        if dir == "up" then
            y = TotemTimers.ActiveProfile.TotemMenuSpacing
        elseif dir == "down" then
            y = -TotemTimers.ActiveProfile.TotemMenuSpacing
        elseif dir == "left" then
            x = -TotemTimers.ActiveProfile.TotemMenuSpacing
        else
            x = TotemTimers.ActiveProfile.TotemMenuSpacing
        end
    end
    local anchor = self.parent
    if self.menuAnchor then
        anchor = self.menuAnchor
    elseif self.alwaysvisible then
        anchor = self.secondanchor
    end
	for i = 1,self.numbuttons do
		local button = self.buttons[i]
		button:ClearAllPoints()
		if i==1 then
			button:SetPoint(CastButtonPositions[parentdir][self.order][dir][1], anchor, CastButtonPositions[parentdir][self.order][dir][2])
		else
			button:SetPoint(CastButtonPositions[parentdir][self.order][dir][3], self.buttons[i-1], CastButtonPositions[parentdir][self.order][dir][4],x,y)
		end
        if self.alwaysvisible and not self.menuAnchor then
            button:SetFrameStrata("MEDIUM")
        else
            button:SetFrameStrata("HIGH")
        end
    end
    self.layout = { positions = CastButtonPositions[parentdir][self.order][dir], anchor = anchor, x = x, y = y }
    if self.extraButton then
        self.extraButton:SetFrameStrata(self.alwaysvisible and not self.menuAnchor and "MEDIUM" or "HIGH")
    end
    self:SetExtraButtonAnchor()
end

-- the extra button follows the last active button (in place of the first one without active buttons);
-- out of combat only, like SetDirection
function TTActionBars:SetExtraButtonAnchor()
    local button, layout = self.extraButton, self.layout
    if not button or not layout or InCombatLockdown() then return end
    local positions = layout.positions
    local last = self.numspells and self.numspells > 0 and self.buttons[self.numspells]
    button:ClearAllPoints()
    if last then
        button:SetPoint(positions[3], last, positions[4], layout.x, layout.y)
    else
        button:SetPoint(positions[1], layout.anchor, positions[2])
    end
end




