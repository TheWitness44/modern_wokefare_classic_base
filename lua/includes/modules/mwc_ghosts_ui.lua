-- Ghosts (IW6) front-end art for the classic base's menus: buttons, tiles, title strips, backings, dividers and markers
-- drawn from the game's own menu pieces (Saluki ghosts/images, copied by CoDTools/ghosts_ui/deploy_ui_assets.py to
-- materials/mwc/ui/ghosts). Ghosts builds its list button from a left cap, a middle and a right cap, authored 64 px
-- tall, that fade in from the left and end in an angled corner; focus swaps in light grey pieces, so text on a focused
-- button goes dark.
AddCSLuaFile()
if SERVER then return end
module("mwc_ghosts_ui", package.seeall)

local PATH = "mwc/ui/ghosts/"
-- the heights the pieces are authored at, and their caps' widths
local BUTTON_HEIGHT, BUTTON_LEFT, BUTTON_MID, BUTTON_RIGHT = 64, 256, 8, 128
local FIELD_HEIGHT, FIELD_CAP = 32, 16
local TITLE_HEIGHT, TITLE_CAP = 32, 32
local BRACKET_HEIGHT = 16
local CORNER_SIZE = 10
-- a locked button only half takes focus, so its padlock stays readable
local LOCKED_FOCUS = 0.35
local PRESS_GLOW = 0.5

Colors = {
    Text = Color(235, 235, 235, 255),
    TextFocus = Color(20, 20, 20, 255),
    -- the selection bar's olive, the markers' yellow and the fail marker's red
    Accent = Color(123, 132, 118, 255),
    Yellow = Color(254, 241, 104, 255),
    Red = Color(199, 36, 22, 255),
    -- bkgd_cas, the create-a-soldier panels' blue-black
    Panel = Color(24, 31, 35, 255)
}

local materials = {}

local function piece(name, x, y, w, h, u0, u1, v0, v1)
    local material = materials[name]
    if not material then
        material = Material(PATH .. name .. ".png", "smooth")
        materials[name] = material
    end
    surface.SetMaterial(material)
    surface.DrawTexturedRectUV(x, y, w, h, u0 or 0, v0 or 0, u1 or 1, v1 or 1)
end

-- A left cap, a stretched middle and a right cap, the caps at their authored aspect for height h, on whole pixels so
-- the joins don't show. A bar too short for both caps keeps the right cap's angled end (cropped from its left) and
-- squeezes the left cap into the rest.
local function slice3(left, middle, right, x, y, w, h, leftWidth, rightWidth, authored)
    local scale = h / authored
    local lw, rw = leftWidth * scale, rightWidth * scale
    local x0, x3 = math.Round(x), math.Round(x + w)
    if w >= lw + rw then
        local x1, x2 = math.Round(x + lw), math.Round(x + w - rw)
        piece(left, x0, y, x1 - x0, h)
        piece(middle, x1, y, x2 - x1, h)
        piece(right, x2, y, x3 - x2, h)
        return
    end
    local cropped = math.min(rw, w * 0.5)
    local x2 = math.Round(x + w - cropped)
    piece(left, x0, y, x2 - x0, h)
    piece(right, x2, y, x3 - x2, h, 1 - cropped / rw, 1)
end

-- Text on a button: its own colour, darkening as the focus fill comes in
function TextColor(focus, base)
    base = base or Colors.Text
    local dark = Colors.TextFocus
    return Color(Lerp(focus, base.r, dark.r), Lerp(focus, base.g, dark.g), Lerp(focus, base.b, dark.b), base.a)
end

-- Ghosts' list button (btn_00a): the dark pieces, the light focused ones faded in by focus (0 to 1), the padlock end
-- when locked, and the glow flashing with press (0 to 1). The focus fill is the light middle right up to the left
-- edge: Ghosts' focused left cap fades in over most of its width, which on the menu's short buttons would leave the
-- dark text on a dark start.
function DrawButton(x, y, w, h, focus, locked, press, alpha)
    alpha = alpha or 255
    focus, press = focus or 0, press or 0
    if locked then focus = focus * LOCKED_FOCUS end
    surface.SetDrawColor(255, 255, 255, locked and alpha or alpha * (1 - focus))
    slice3("btn_00a_ltcap", "btn_00a_mid", locked and "btn_00a_rtcap_d" or "btn_00a_rtcap", x, y, w, h, BUTTON_LEFT,
        BUTTON_RIGHT, BUTTON_HEIGHT)
    if focus > 0 then
        surface.SetDrawColor(255, 255, 255, alpha * focus)
        slice3("btn_00a_mid_f", "btn_00a_mid_f", "btn_00a_rtcap_f_pc", x, y, w, h, BUTTON_MID, BUTTON_RIGHT,
            BUTTON_HEIGHT)
    end
    if press > 0 then
        surface.SetDrawColor(255, 255, 255, alpha * press * PRESS_GLOW)
        piece("btn_00a_glow", x, y, w, h)
    end
end

-- The small dark field (btn_00b), for drop-downs and text entry
function DrawField(x, y, w, h, alpha)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    slice3("btn_00b_ltcap", "btn_00b_mid", "btn_00b_rtcap", x, y, w, h, FIELD_CAP, FIELD_CAP, FIELD_HEIGHT)
end

-- A popup's title strip, dark with angled ends
function DrawTitleBar(x, y, w, h, alpha)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    slice3("box_popup_titlebar_lt", "box_popup_titlebar_mid", "box_popup_titlebar_rtcap", x, y, w, h, TITLE_CAP,
        TITLE_CAP, TITLE_HEIGHT)
end

-- The white corner mark of Ghosts' item tiles
function DrawCorner(x, y, size, alpha)
    local c = Colors.Text
    surface.SetDrawColor(c.r, c.g, c.b, alpha or 255)
    piece("btn_cas_item_topleft", x, y, size or CORNER_SIZE, size or CORNER_SIZE)
end

-- A create-a-soldier tile: the blue-black fill, its brackets along the top and bottom and the corner mark, with the
-- white focus fill faded in by focus and brightened by press
function DrawTile(x, y, w, h, focus, press, alpha)
    alpha = alpha or 255
    focus, press = focus or 0, press or 0
    surface.SetDrawColor(255, 255, 255, alpha)
    piece("bkgd_cas", x, y, w, h)
    if focus > 0 then
        surface.SetDrawColor(255, 255, 255, alpha * math.min(focus * (1 + press * PRESS_GLOW), 1))
        piece("btn_cas_fill_f", x, y, w, h)
    end
    local bracket = math.min(BRACKET_HEIGHT, h * 0.25)
    surface.SetDrawColor(255, 255, 255, alpha * Lerp(focus, 0.45, 1))
    piece("btn_cas_top", x, y, w, bracket)
    piece("btn_cas_top", x, y + h - bracket, w, bracket, 0, 1, 1, 0)
    DrawCorner(x, y, CORNER_SIZE, alpha)
end

-- Ghosts' white fade tinted (black by default): solid at the left, or at the right with fromRight, gone at the other
function DrawBacking(x, y, w, h, alpha, fromRight, r, g, b)
    surface.SetDrawColor(r or 0, g or 0, b or 0, alpha or 255)
    piece(fromRight and "box_white_gradient_fade_rt" or "box_white_gradient_fade", x, y, w, h)
end

-- The olive selection bar with its shadow below
function DrawAccentLine(x, y, w, alpha)
    alpha = alpha or 255
    surface.SetDrawColor(255, 255, 255, alpha * 0.6)
    piece("navbar_selection_bar_shadow", x, y + 2, w, BRACKET_HEIGHT)
    surface.SetDrawColor(255, 255, 255, alpha)
    piece("navbar_selection_bar", x, y - 2, w, 4)
end

-- A panel: the blue-black fill, the selection bar along its top and the corner mark
function DrawPanel(x, y, w, h, alpha)
    alpha = alpha or 230
    local c = Colors.Panel
    surface.SetDrawColor(c.r, c.g, c.b, alpha)
    surface.DrawRect(x, y, w, h)
    surface.SetDrawColor(255, 255, 255, 255)
    piece("navbar_selection_bar", x, y, w, 2)
    DrawCorner(x, y)
end

-- Thin white lines, faded at their ends
function DrawDivider(x, y, w, alpha)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    piece("line_horizontal", x, y, w, 2)
end

function DrawVerticalLine(x, y, h, alpha)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    piece("line_vertical", x, y, 2, h)
end

-- The yellow diamond: filled for a favourite, outlined otherwise
function DrawDiamond(x, y, size, outline, alpha)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    piece(outline and "checkbox_current" or "checkbox_completed", x, y, size, size)
end

-- A small white chevron, as on Ghosts' option pickers
function DrawOptionArrow(x, y, size, alpha)
    surface.SetDrawColor(255, 255, 255, alpha or 255)
    piece("widg_option_arrow", x, y, size, size)
end

-- Behind a popup: a dark wash, deeper at the top and bottom
function DrawScreenDim(w, h, alpha)
    alpha = alpha or 255
    surface.SetDrawColor(0, 0, 0, alpha * 0.45)
    surface.DrawRect(0, 0, w, h)
    surface.SetDrawColor(255, 255, 255, alpha * 0.8)
    piece("gradient_top", 0, 0, w, h * 0.25)
    piece("gradient_bottom", 0, h * 0.75, w, h * 0.25)
end

-- Ghosts' scroll bar on a DVScrollBar: a faint track line, the arrow boxes and a light grip (only the painting; the
-- bar's behaviour stays)
function SkinScrollBar(vbar)
    function vbar:Paint(w, h)
        DrawVerticalLine(w * 0.5 - 1, 0, h, 120)
    end
    function vbar.btnUp:Paint(w, h)
        surface.SetDrawColor(255, 255, 255, self:IsHovered() and 255 or 190)
        piece("widg_scrollbar_top_arrow", 0, 0, w, w)
    end
    function vbar.btnDown:Paint(w, h)
        surface.SetDrawColor(255, 255, 255, self:IsHovered() and 255 or 190)
        piece("widg_scrollbar_bot_arrow", 0, h - w, w, w)
    end
    function vbar.btnGrip:Paint(w, h)
        local c = Colors.Text
        surface.SetDrawColor(c.r, c.g, c.b, self:IsHovered() and 255 or 170)
        surface.DrawRect(w * 0.5 - 2, 2, 4, h - 4)
    end
end
