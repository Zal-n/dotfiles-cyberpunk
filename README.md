# Cyberpunk Dotfiles

A neon cyberpunk desktop environment for **Arch Linux**, with [Niri](https://github.com/YaLTeR/niri) and [Hyprland](https://hypr.land/) compositor configurations and a shared [Quickshell](https://quickshell.org/) desktop.

The configuration combines a shared cyan, magenta, and yellow palette across the compositor, shell, terminal, launcher, status bar, and Fish prompt.

## Included

- **Niri and Hyprland**: compositor configs with matching common actions, workspace navigation, styling, and Quickshell startup
- **Quickshell**: top bar, application launcher, control center, settings window, and wallpaper handling
- **Kitty**: JetBrains Mono Nerd Font and synchronized terminal colors
- **Fish**: themed command-line colors plus `fetch` and `top` aliases
- **Zen Browser**: browser chrome theme using the shared cyberpunk palette
- **Theme**: shared colors in `theme/palette.json`
- **Wallpaper**: themed picker, wallpaper IPC, and configurable wallpaper directory

## Requirements

- Arch Linux with `pacman`
- A running Wayland session
- `sudo` access
- `yay` or another AUR helper for `quickshell-git`

The deployment script installs these packages:

- `niri`
- `hyprland`
- `hyprlock`
- `quickshell-git`
- `qt6-declarative`
- `qt6-wayland`
- `pipewire` and `wireplumber`
- `brightnessctl`
- `grim`
- `slurp`
- `playerctl`
- `kitty`
- `fish`
- `fastfetch`
- `btop`
- `ttf-jetbrains-mono-nerd`

## Installation

Clone the repository and run the deployment script:

```bash
git clone https://github.com/sbalazs222/dotfiles-cyberpunk.git
cd dotfiles-cyberpunk
chmod +x deploy.sh
./deploy.sh
```

The script installs dependencies and creates the main configuration directories under `~/.config`. Copy or symlink the repository's configuration files into those directories as needed for your setup:

```bash
mkdir -p ~/.config/{theme,quickshell,niri,hypr,kitty,fish}
cp -r theme/* ~/.config/theme/
cp -r quickshell/.config/quickshell/. ~/.config/quickshell/
cp -r niri/.config/niri/. ~/.config/niri/
cp -r hypr/.config/hypr/. ~/.config/hypr/
cp kitty/.config/kitty/kitty.conf ~/.config/kitty/kitty.conf
cp -r fish/.config/fish/. ~/.config/fish/
```

Start either Niri or Hyprland from your display manager or TTY. Both configs start Quickshell and detect the active compositor for session-specific actions.

## Keybindings

The default Niri modifier is `Mod` (typically the Super/Windows key).

| Binding | Action |
| --- | --- |
| `Mod + T` | Open Kitty |
| `Mod + D` | Open the configured browser |
| `Mod + A` | Toggle Quickshell application launcher |
| `Mod + C` | Toggle Quickshell control center |
| `Mod + W` | Open the wallpaper picker |
| `Mod + E` | Open the configured file manager |
| `Mod + X` | Toggle the power menu |
| `Mod + F` | Maximize the focused column (Niri); toggle fullscreen (Hyprland) |
| `Mod + Shift + F` | Toggle fullscreen |
| `Mod + Q` | Close the focused window |
| `Mod + H` / `Mod + Left` | Focus the column to the left |
| `Mod + L` / `Mod + Right` | Focus the column to the right |
| `Mod + J` / `Mod + Down` | Focus the window or workspace below |
| `Mod + K` / `Mod + Up` | Focus the window or workspace above |
| `Mod + 1` ... `Mod + 4` | Focus workspace 1 through 4 |
| `Mod + Shift + 1` ... `Mod + Shift + 4` | Move the column to workspace 1 through 4 |
| `Print` | Take a region screenshot |
| `Mod + Shift + P` | Power off monitors |
| `Mod + Shift + E` | Exit the active compositor |

Hyprland uses its closest available layout equivalents for Niri-specific actions such as maximizing a column and resizing; both `Mod + F` and `Mod + Shift + F` toggle fullscreen there. Its layout remains Hyprland's configured `dwindle` layout.

## Customization

- Change shared colors and font settings in `theme/palette.json`.
- Adjust monitor resolution and scale in `niri/.config/niri/config.kdl` or `hypr/.config/hypr/hyprland.lua`.
- Edit Quickshell components under `quickshell/components/`.
- Open the wallpaper picker with `Mod + W`. It scans the current wallpaper's directory; optionally set `desktop.wallpaperDirectory` in `~/.config/quickshell/config.json` to choose another folder.
- Set a wallpaper through the wallpaper IPC:

```bash
quickshell ipc call wallpaper set "$HOME/.config/quickshell/wallpaper.png"
```

Clear it with `quickshell ipc call wallpaper clear`.

### Zen Browser

The Zen theme is in `zen/userChrome.css`. Open `about:support`, click **Open Profile Folder**,
create a `chrome` directory, and copy the file there:

```bash
mkdir -p "$PROFILE/chrome"
cp zen/userChrome.css "$PROFILE/chrome/userChrome.css"
```

Set `toolkit.legacyUserProfileCustomizations.stylesheets` to `true` in `about:config`, then
restart Zen. The CSS uses the system `prefers-color-scheme` setting and switches between dark
and light variants automatically.

## Notes

The supplied Niri and Hyprland monitor blocks target an `eDP-1` display at scale 1.5. Adjust or remove those blocks if your monitor differs. The deployment script prepares dependencies and directories; it does not replace existing files automatically.

## License

No license has been specified yet.