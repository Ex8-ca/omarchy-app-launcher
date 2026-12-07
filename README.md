# App Launcher

A folder-based app launcher plugin for Omarchy, inspired by the classic folder grid layout.

![Preview](preview.png)

## Features

- **Folder categories**: Apps organized into folders (Internet, Social, AI, Office, Creative, Media, Games, Developer, System, Utilities)
- **Frequent apps row**: Quick access to your most-used apps at the top
- **Search**: Type to filter apps instantly
- **Glass-morphism design**: Semi-transparent dark theme that follows your Omarchy theme
- **Auto-categorization**: Apps automatically sorted by their desktop file categories

## Install

```bash
omarchy plugin add github.com/Ex8-ca/omarchy-app-launcher.git --enable --yes
```

## Keybinding

Add to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + A", "App Launcher", "omarchy-shell shell toggle ex8.app-launcher '{}'")
```

## Configuration

The plugin stores its config at `~/.config/omarchy/app-launcher.json`:

```json
{
  "frequent": ["com.google.Chrome", "org.telegram.desktop", "claude-code"],
  "folders": [
    { "name": "INTERNET", "icon": "󰖟", "apps": [] },
    ...
  ]
}
```

## Requirements

- Omarchy 4.x with omarchy-shell (Quickshell 0.3+)

## License

MIT
