# Рабочее окружение Hyprland для Arch Linux

Репозиторий разворачивается в `~/.config`. Основной конфиг — `hypr/hyprland.lua`. Он проверен с Hyprland 0.57.2. Профиль рассчитан на два выхода, `eDP-1` и `HDMI-A-1`, с русской и английской раскладками.

## Пакеты

В таблице указаны имена пакетов Arch Linux для команд из конфигов. Пакеты из подключённых репозиториев устанавливаются через `sudo pacman -S --needed <имена пакетов>`. Для отдельных приложений ниже указаны имена локальных сборок и внешние компоненты.

| Компонент | Пакеты |
| --- | --- |
| Сеанс Wayland, вход с tty1 и диалоги авторизации | `hyprland`, `uwsm`, `xorg-xwayland`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk`, `hyprpolkitagent`, `polkit`, `dbus`, `systemd` |
| Рабочий стол и уведомления | `waybar`, `rofi`, `kitty`, `mako`, `libnotify`, `hyprpaper`, `hypridle`, `hyprlock`, `hyprsunset`, `kanshi`, `swayosd`, `brightnessctl` |
| Сеть, Bluetooth и сменные диски | `networkmanager`, `network-manager-applet`, `bluez`, `bluez-utils`, `blueman`, `udiskie`, `udisks2` |
| Звук и управление плеерами | `pipewire`, `pipewire-audio`, `pipewire-pulse`, `wireplumber`, `libpulse` (команда `pactl`), `pavucontrol`, `playerctl` |
| Буфер обмена, снимки и запись экрана | `wl-clipboard`, `cliphist`, `grim`, `slurp`, `satty`, `wf-recorder` |
| Оболочка и скрипты | `bash`, `zsh`, `python`, `jq`, `curl`, `coreutils`, `procps-ng`, `psmisc`, `xdg-user-dirs`, `git` |
| Интерактивный терминал | `fzf`, `zsh-syntax-highlighting`, `zsh-autosuggestions`, `starship`, `zoxide`, `eza`, `bat`, `fd`, `file`, `chafa`, `poppler`, `btop`, `nano`, `nano-syntax-highlighting`. Для просмотра картинок также поддерживается `viu` |
| Оформление GTK, Qt и шрифты | `kvantum`, `qt6ct`, `adwaita-icon-theme`, `otf-geist-mono-nerd`, `ttf-nerd-fonts-symbols-mono`, `ttf-jetbrains-mono`, `noto-fonts` |
| Браузер, файлы и изображения | `firefox`, `dolphin`, `gwenview` |
| Дополнительные функции | `openvpn` и `sudo` для VPN из Waybar, `mpvpaper` для видео на экране блокировки, `neofetch` для сохранённого профиля терминала |

**Приложения автозапуска.** Используются `telegram-desktop` (команда `Telegram`), `discord`, `vscodium` (команда `codium`), `yandex-music`, `v2rayn`, `chatgpt-bin` и `openai-codex`. Для Пачки нужен исполняемый AppImage. Для записи Mattermost в XDG Autostart нужен клиент с командой `/usr/bin/mattermost-desktop`. Доступность сторонних сборок зависит от подключённых репозиториев.

## Развёртывание

1. На новом пользователе клонируйте репозиторий в пустой `~/.config`. Если каталог уже содержит настройки, клонируйте в отдельную папку и перенесите нужные файлы после сравнения.
2. Для загрузки конфигурации zsh задайте в `~/.zshenv` строку `export ZDOTDIR="$HOME/.config/zsh"`. При входе через zsh на tty1 профиль запустит Hyprland. Имена выходов можно узнать через `hyprctl monitors`. Привязки мониторов заданы в `hypr/modules/personal.lua`, `windowrules.lua` и `keybindings.lua`.
3. Для сетевого автозапуска один раз откройте v2rayN и настройте режим прокси или TUN. Скрипт `hypr/scripts/wait-v2rayn.sh` ждёт появления читаемой конфигурации. При выключенном прокси он пропускает приложения сразу, при включённом проверяет соединение. Приложения и рабочие столы перечислены в `hypr/scripts/start-network-apps.sh`. Этот скрипт вызывает пользовательский запускатель Discord в `~/.local/bin/discord-proxy`. Для обычного подключения укажите вместо него команду `discord`. Пачку положите в каталог из `xdg-user-dir DOWNLOAD` под именем `Pachca-linux-x86_64.AppImage`.
4. Для отключения звука при блокировке выполните `bash ~/.config/hypr/scripts/install-hyprlock-audio.sh` от своего пользователя в запущенном Hyprland. Установщик создаёт демон, запускатель и пользовательскую службу systemd.
5. Проверьте конфиг командой `Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua"`. После входа команда `hyprctl configerrors` покажет ошибки активной сессии.

Обои двух мониторов, прозрачный фон kitty и видео для экрана блокировки входят в репозиторий и лежат в `required/`. Их используют `hypr/hyprpaper.conf`, `kitty/colors.conf` и `hypr/scripts/lock-osaka.sh`.

## Локальные файлы

| Функция | Что подготовить |
| --- | --- |
| Дополнение команд в zsh | Плагин `Aloxaf/fzf-tab` в подкаталоге `fzf-tab` каталога загрузок. Профиль загружает оттуда `fzf-tab.plugin.zsh` |
| VPN из Waybar | Собственный профиль `wize-split-linux.ovpn` в каталоге загрузок |
| Лайки Яндекс Музыки | Переменная `YANDEX_MUSIC_TOKEN` в пользовательском `~/.env`; zsh читает файл, если он существует |

В `.gitignore` перечислены разрешённые пути. При добавлении нового конфига или скрипта добавьте туда его путь. Экспорты браузеров, данные приложений, кэши и резервные копии остаются локальными. SVG в теме Kvantum и значки Waybar входят в исходники оформления.
