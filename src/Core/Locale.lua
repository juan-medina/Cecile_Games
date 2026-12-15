-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Locale: Pure-Lua 5.1 localization engine and shared shell/UI strings (enUS + esES for all Spanish clients).

local _, ns = ...

local gsub = string.gsub
local upper = string.upper

local SPANISH_UPPER_MAP = {
    ["á"] = "Á",
    ["é"] = "É",
    ["í"] = "Í",
    ["ó"] = "Ó",
    ["ú"] = "Ú",
    ["ü"] = "Ü",
    ["ñ"] = "Ñ",
}

local IDENTITY_MT = {
    __index = function(_, k)
        return k
    end,
}

local VALID_LANGUAGES = {
    auto = true,
    enUS = true,
    esES = true,
}

---@class GamesLocaleBundle
---@field domain string
---@field entries table<string, table<string, string>>
---@field target table<string, string>

---@class GamesLocale
---@field bundles table<string, GamesLocaleBundle>
---@field IDENTITY table<string, string>
---@field DEFAULT_LANGUAGE string
---@field LANGUAGES { key: string, labelKey?: string, label?: string }[]
local Locale = {}
ns.Locale = Locale

Locale.bundles = {}
Locale.IDENTITY = setmetatable({}, IDENTITY_MT)
Locale.DEFAULT_LANGUAGE = "auto"
Locale.LANGUAGES = {
    { key = "auto", labelKey = "LANG_AUTO" },
    { key = "enUS", label = "English" },
    { key = "esES", label = "Español" },
}

local activeSetting = Locale.DEFAULT_LANGUAGE
---@type fun(activeCode: string, setting: string)[]
local changeListeners = {}

local function PopulateBundle(bundle, activeCode)
    local target = bundle.target
    for k in pairs(target) do
        target[k] = nil
    end
    local isSpanish = Locale.IsSpanish(activeCode)
    for key, langs in pairs(bundle.entries) do
        if type(langs) == "table" then
            local val = langs[activeCode]
            if val == nil and isSpanish then val = langs.esES end
            if val == nil then val = langs.enUS end
            target[key] = val
        end
    end
end

---@param lang any
---@return string
function Locale.ClampLanguage(lang)
    if type(lang) == "string" and VALID_LANGUAGES[lang] then return lang end
    return Locale.DEFAULT_LANGUAGE
end

---@return string
function Locale.GetSystemCode()
    if type(ns._localeOverride) == "string" and ns._localeOverride ~= "" then return ns._localeOverride end
    if GetLocale then
        local code = GetLocale()
        if type(code) == "string" and code ~= "" then return code end
    end
    return "enUS"
end

---@param setting? string
---@return string
function Locale.ResolveCode(setting)
    local clamped = Locale.ClampLanguage(setting)
    if clamped == "enUS" or clamped == "esES" then return clamped end
    return Locale.GetSystemCode()
end

---@return string
function Locale.GetLanguage()
    return activeSetting
end

---@return string
function Locale.GetCode()
    return Locale.ResolveCode(activeSetting)
end

---@param fn fun(activeCode: string, setting: string)
function Locale.OnChange(fn)
    if type(fn) ~= "function" then error("Games.Locale.OnChange expected a function", 2) end
    changeListeners[#changeListeners + 1] = fn
end

---@param setting? string
---@return string
function Locale.Apply(setting)
    activeSetting = Locale.ClampLanguage(setting)
    local activeCode = Locale.ResolveCode(activeSetting)
    for _, bundle in pairs(Locale.bundles) do
        PopulateBundle(bundle, activeCode)
    end
    for _, fn in ipairs(changeListeners) do
        fn(activeCode, activeSetting)
    end
    return activeCode
end

---@param code string|nil
function Locale.SetCode(code)
    ns._localeOverride = code
    Locale.Apply(activeSetting)
end

---@param code any
---@return boolean
function Locale.IsSpanish(code)
    return type(code) == "string" and code:sub(1, 2):lower() == "es"
end

---@param str any
---@return string
function Locale.Upper(str)
    if type(str) ~= "string" then return "" end
    local out = upper(str)
    for lo, hi in pairs(SPANISH_UPPER_MAP) do
        out = gsub(out, lo, hi)
    end
    return out
end

---@param domain string
---@param entries table<string, table<string, string>>
---@return table<string, string>
function Locale.Register(domain, entries)
    if type(domain) ~= "string" or domain == "" then error("Games.Locale.Register requires a non-empty domain", 2) end
    if type(entries) ~= "table" then error("Games.Locale.Register requires an entries table", 2) end

    local resolved = setmetatable({}, IDENTITY_MT)
    local bundle = {
        domain = domain,
        entries = entries,
        target = resolved,
    }
    Locale.bundles[domain] = bundle
    PopulateBundle(bundle, Locale.GetCode())
    return resolved
end

---@type table<string, table<string, string>>
local STRINGS = {
    ADDON_NAME = { enUS = "Cecile Games", esES = "Cecile Games" },
    CHAT_PREFIX = { enUS = "|cff22d3ee[Cecile Games]|r ", esES = "|cff22d3ee[Cecile Games]|r " },

    -- Buttons & common actions
    BTN_SETTINGS = { enUS = "Settings", esES = "Ajustes" },
    BTN_NEW_RUN = { enUS = "New Run", esES = "Reiniciar" },
    BTN_TUTORIAL = { enUS = "Tutorial", esES = "Tutorial" },
    BTN_GAMES = { enUS = "Games", esES = "Juegos" },
    BTN_SKIP_TUTORIAL = { enUS = "Skip Tutorial >>", esES = "Omitir tutorial >>" },
    BTN_CLOSE = { enUS = "Close", esES = "Cerrar" },
    BTN_DONE = { enUS = "Done", esES = "Listo" },
    BTN_PLAY = { enUS = "Play", esES = "Jugar" },
    BTN_RESUME = { enUS = "Resume", esES = "Reanudar" },
    BTN_PLAY_AGAIN = { enUS = "Play Again", esES = "Jugar de nuevo" },
    BTN_SWITCH_GAME = { enUS = "Switch Game", esES = "Cambiar juego" },
    BTN_PLAY_TUTORIAL = { enUS = "Play Tutorial", esES = "Ver tutorial" },
    BTN_SKIP_TO_GAME = { enUS = "Skip to Game", esES = "Ir al juego" },
    BTN_START_PLAYING = { enUS = "Start Playing >>", esES = "Empezar >>" },
    BTN_REPLAY_TUTORIAL = { enUS = "Replay Tutorial", esES = "Repetir tutorial" },
    BTN_RESET_PROGRESS = { enUS = "Reset Progress", esES = "Reiniciar progreso" },
    BTN_RESET_CONFIRM = { enUS = "Click Again to Reset", esES = "Confirmar reinicio" },
    BTN_OPEN_SETTINGS = { enUS = "Open Settings", esES = "Abrir ajustes" },

    -- Sidebar & GameBase
    TOP_LIST_EMPTY = { enUS = "No finished runs yet", esES = "Aún no hay partidas" },
    LEVEL_UP_POPUP = { enUS = "LEVEL UP! Lv. %d", esES = "¡SUBES DE NIVEL! Nv. %d" },

    -- Minimap tooltip
    MINIMAP_LEFT_CLICK = { enUS = "Left-click: Open / Close", esES = "Clic izquierdo: Abrir / Cerrar" },
    MINIMAP_RIGHT_CLICK = { enUS = "Right-click: Settings", esES = "Clic derecho: Ajustes" },
    MINIMAP_DRAG = { enUS = "Drag to move icon", esES = "Arrastra para mover el icono" },

    -- Tutorial chrome
    TUTORIAL_BADGE = { enUS = "TUTORIAL", esES = "TUTORIAL" },
    TUTORIAL_SUBTITLE = { enUS = "Learn the Mechanics", esES = "Aprende a jugar" },
    TUTORIAL_DEFAULT_GUIDE = {
        enUS = "Follow the on-screen instructions to complete this step!",
        esES = "¡Sigue las instrucciones para completar este paso!",
    },
    HEADER_TUTORIAL_FMT = { enUS = "TUTORIAL · %s", esES = "TUTORIAL · %s" },
    TUTORIAL_BANNER_TITLE_FMT = { enUS = "TUTORIAL · STEP %d OF %d · %s", esES = "TUTORIAL · PASO %d DE %d · %s" },
    TUTORIAL_STEP_FMT = { enUS = "Step %d of %d", esES = "Paso %d de %d" },
    TUTORIAL_OFFER_NOTE = {
        enUS = "You can replay the tutorial anytime from the top bar.",
        esES = "Puedes repetir el tutorial en cualquier momento desde la barra superior.",
    },
    TUTORIAL_WELCOME_FMT = { enUS = "Welcome to %s!", esES = "¡Bienvenido a %s!" },
    TUTORIAL_OFFER_DEFAULT_FMT = {
        enUS = "%s\n\nWould you like a quick tutorial?",
        esES = "%s\n\n¿Quieres ver un tutorial?",
    },
    TUTORIAL_COMPLETE_TITLE = { enUS = "Tutorial Complete!", esES = "¡Tutorial completado!" },
    TUTORIAL_COMPLETE_DEFAULT_FMT = {
        enUS = "You've mastered %s!\n\nReady to play?",
        esES = "¡Ya dominas %s!\n\n¿Listo para jugar?",
    },

    -- Progression & XP bar
    RANK_1 = { enUS = "Novice", esES = "Novato" },
    RANK_5 = { enUS = "Tavern Regular", esES = "Parroquiano" },
    RANK_10 = { enUS = "Adept", esES = "Adepto" },
    RANK_15 = { enUS = "Tactician", esES = "Táctico" },
    RANK_25 = { enUS = "Veteran", esES = "Veterano" },
    RANK_35 = { enUS = "Strategist", esES = "Estratega" },
    RANK_45 = { enUS = "Master", esES = "Maestro" },
    RANK_55 = { enUS = "Grandmaster", esES = "Gran maestro" },
    RANK_60 = { enUS = "Champion of Azeroth", esES = "Campeón de Azeroth" },
    MSG_LEVEL_UP_FMT = {
        enUS = "Level Up! You reached Level %d (%s)!",
        esES = "¡Subes de nivel! ¡Has alcanzado el nivel %d (%s)!",
    },
    XP_TOOLTIP_TITLE_FMT = { enUS = "Level %d — %s", esES = "Nivel %d — %s" },
    XP_TOOLTIP_PROGRESS = { enUS = "Progress:", esES = "Progreso:" },
    XP_BAR_FMT = { enUS = "%d / %d XP (%d%%)", esES = "%d / %d EXP (%d%%)" },
    XP_TOOLTIP_LIFETIME = { enUS = "Lifetime XP:", esES = "EXP acumulada:" },
    XP_TOOLTIP_NOTE = { enUS = "Earned by playing.", esES = "Se obtiene jugando." },
    XP_LEVEL_BAR_FMT = { enUS = "LVL %d · %s", esES = "NV %d · %s" },

    -- Game picker modal
    PICKER_TITLE = { enUS = "Choose a Game", esES = "Elige un juego" },
    PICKER_SUBTITLE = {
        enUS = "Select a mini-game to play or replay its tutorial.",
        esES = "Selecciona un minijuego para jugar o repetir su tutorial.",
    },
    PICKER_TIP = {
        enUS = "Tip: /cg <name> opens a game directly.",
        esES = "Consejo: /cg <nombre> abre un juego directamente.",
    },
    PICKER_ACTIVE = { enUS = "ACTIVE", esES = "ACTIVO" },

    -- Settings & Result modals
    SETTINGS_TITLE = { enUS = "Settings", esES = "Ajustes" },
    SETTING_FLIGHT_LABEL = { enUS = "Open on Flight Paths", esES = "Abrir en rutas de vuelo" },
    SETTING_FLIGHT_SUB = {
        enUS = "Auto-open when boarding & close on landing",
        esES = "Se abre al empezar el vuelo y cierra al aterrizar",
    },
    SETTING_SOUND_LABEL = { enUS = "Sound Effects", esES = "Efectos de sonido" },
    SETTING_SOUND_SUB = {
        enUS = "Play chimes and fanfare in mini-games",
        esES = "Reproduce sonidos en los minijuegos",
    },
    SETTING_MINIMAP_LABEL = { enUS = "Minimap Button", esES = "Botón del minimapa" },
    SETTING_MINIMAP_SUB = { enUS = "Show button on the minimap", esES = "Muestra el botón en el minimapa" },
    SETTING_LANG_LABEL = { enUS = "Language", esES = "Idioma" },
    SETTING_LANG_SUB = { enUS = "Default: System locale", esES = "Por defecto: idioma del sistema" },
    LANG_AUTO = { enUS = "System", esES = "Sistema" },
    TOGGLE_ON = { enUS = "ON", esES = "SÍ" },
    TOGGLE_OFF = { enUS = "OFF", esES = "NO" },
    RESULT_DEFAULT_TITLE = { enUS = "Game Over", esES = "Fin de la partida" },
    RESULT_XP_LABEL = { enUS = "XP Earned:", esES = "EXP ganada:" },
    RESULT_XP_LINE_FMT = { enUS = "XP Earned: +%d (Lv. %d)", esES = "EXP ganada: +%d (Nv. %d)" },
    RESULT_LEVEL_UP_FMT = {
        enUS = "\n|cffffd100LEVEL UP! Reached Level %d (%s)!|r",
        esES = "\n|cffffd100¡SUBES DE NIVEL! ¡Has alcanzado el nivel %d (%s)!|r",
    },

    -- Lifecycle & Events
    MSG_IN_COMBAT = { enUS = "Cannot open while in combat.", esES = "No se puede abrir en combate." },
    MSG_PROGRESS_RESET = { enUS = "Progress reset.", esES = "Progreso reiniciado." },
    OPTIONS_DESC = {
        enUS = "Configure settings or open the game collection.",
        esES = "Configura los ajustes o abre la lista de juegos.",
    },
    MSG_LANDED = { enUS = "Landed — your game has been saved.", esES = "Has aterrizado — partida guardada." },
    MSG_LOADED = { enUS = "Loaded! Type /cg, /cgames, or /cecilegames to play.", esES = "¡Cargado! Escribe /cg, /cgames o /cecilegames para jugar." },
    MSG_COMBAT_HIDDEN = { enUS = "Hidden while in combat (game saved).", esES = "Oculto en combate (partida guardada)." },
    MSG_USAGE = {
        enUS = "Usage: /cg | /cg list | /cg <game> | /cg tutorial | /cg settings | /cg reset",
        esES = "Uso: /cg | /cg list | /cg <juego> | /cg tutorial | /cg settings | /cg reset",
    },
}

ns.L = Locale.Register("Core", STRINGS)
