-- Основной конфиг. Порядок соответствует исходному hyprland.conf.
require("modules.colors")
require("modules.environment")
require("modules.monitors")
require("modules.appearance")
require("modules.theme")
require("modules.input")
require("modules.keybindings")
require("modules.windowrules")
require("modules.autostart")

-- Личные правила применяются после общих.
require("modules.personal")

-- Последняя строка исходного конфига. Через прозрачный hyprlock видно видео Осаки.
hl.config({ misc = { session_lock_xray = true } })
