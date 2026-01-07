# Quick Start Guide

## Prerequisites

You need Godot 4.2 or later installed on your system.
Download from: https://godotengine.org/download

## Opening the Project

1. Open Godot Engine
2. Click "Import"
3. Navigate to this folder and select `project.godot`
4. Click "Import & Edit"

## Running the Game

### Option 1: Run in Godot Editor (Recommended for Testing)

1. Open the project in Godot
2. Press **F5** or click the "Play" button (▶️) in the top right
3. The game will launch in a new window

### Option 2: Testing Multiplayer Locally

1. Run the game (F5)
2. Click "Host Game"
3. Click "Start Game"
4. Run the game again in a second instance (F6 for a second window)
5. In the second window, click "Join Game" (leave IP as default for localhost)
6. Both players can now play together!

### Option 3: Export for Browser

1. In Godot, go to **Project > Export**
2. If "HTML5" preset is not visible:
   - Click "Add..."
   - Select "Web"
3. Select the "HTML5" preset
4. Click "Export Project"
5. Choose a destination folder
6. Open the exported `index.html` in a web browser

**Important for Browser Multiplayer:**
- The browser version has networking limitations
- For multiplayer, consider using Godot's WebRTC or WebSocket
- Local network play requires a web server (not just opening the file)
- You can use `python3 -m http.server` in the export folder

## Controls Summary

- **WASD** or **Arrow Keys**: Move
- **Left Click** or **Space**: Swing net
- **Right Click** or **E**: Use ability (when you have one)

## Troubleshooting

### "Can't open project" error
- Make sure you're using Godot 4.2 or later
- Check that all files were copied correctly

### Multiplayer not working
- Make sure both instances are on the same network
- Check that port 7777 is not blocked by firewall
- For browser version, use a proper web server

### Missing sprites/textures
- The game uses placeholder textures (colored rectangles)
- You can replace them with custom sprites by editing the scene files

## Customizing the Game

### Adding Custom Sprites

1. Import your sprite images into the `assets/sprites/` folder
2. Open the relevant scene file (e.g., `scenes/Player.tscn`)
3. Select the Sprite2D node
4. In the Inspector, set the Texture to your imported image

### Adjusting Bug Behavior

Edit the bug scene files in `scenes/bugs/`:
- **speed**: How fast the bug moves
- **difficulty**: How often it changes direction
- **points**: Score value
- **ability_granted**: What ability it gives when caught
- **ability_ammo**: How many uses of the ability

### Adding New Bug Types

1. Duplicate an existing bug scene in `scenes/bugs/`
2. Rename it and adjust the properties
3. Add it to the `bug_scenes` dictionary in `scripts/Main.gd`

Have fun catching bugs!
