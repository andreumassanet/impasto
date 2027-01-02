-- ╭──────────────────────────────────────────────────────────────────────────╮
-- │                                                                          │
-- │   P R O G R A M S                                                        │
-- │   default applications · consumed by other modules                       │
-- │                                                                          │
-- │   github.com/andreumassanet/impasto                                      │
-- │                                                                          │
-- ╰──────────────────────────────────────────────────────────────────────────╯

-- Single place declaring which program does what. To use it:
--     local apps = require("modules.programs")

local apps = {
    terminal     = "kitty",
    file_manager = "nautilus --new-window",

    -- The system default browser.
    browser      = [[gtk-launch "$(xdg-settings get default-web-browser)"]],
}

-- custom/programs.lua returns a table with the ones to change. An error in it
-- is ignored: the keybinds load this file.
if package.searchpath("custom.programs", package.path) then
    local ok, own = pcall(require, "custom.programs")
    if ok and type(own) == "table" then
        for name, command in pairs(own) do apps[name] = command end
    end
end

return apps
