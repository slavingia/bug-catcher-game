# Bug Catcher Gnome - Multiplayer Bug Catching Game

A fun 2D multiplayer game where you play as a gnome catching bugs with different abilities!

## Features

- **Multiplayer Support**: Play with up to 4 players over local network
- **Different Bug Types**:
  - **Ant** (Easy): Slow-moving, easy to catch (5 points)
  - **Fly** (Normal): Medium speed, moderate difficulty (10 points)
  - **Bee** (Hard): Fast-moving, grants Spear ability when caught (25 points, 3 uses)
  - **Spider** (Very Hard): Erratic movement, high points (50 points)

- **Abilities**:
  - **Net**: Default catching tool (Left Click or Space)
  - **Spear**: Projectile weapon granted by catching bees (Right Click or E)

## Controls

- **WASD** or **Arrow Keys**: Move your gnome
- **Left Click** or **Space**: Swing net to catch bugs
- **Right Click** or **E**: Use special ability (when available)

## How to Play

### Multiplayer Setup

1. **Host a Game**:
   - Click "Host Game" button
   - Wait for other players to join
   - Click "Start Game" when ready

2. **Join a Game**:
   - Enter the host's IP address (or leave blank for localhost)
   - Click "Join Game"
   - Wait for the host to start the game

### Gameplay

1. Move around the map using WASD or arrow keys
2. Use your net to catch bugs
3. Different bugs move at different speeds - time your swings!
4. Catch bees to get the spear ability
5. Compete with other players to catch the most bugs

## Running the Game

### Desktop App (RECOMMENDED)

The easiest way to play:

```bash
godot --path . scenes/Main.tscn
```

Or open the project in Godot 4.2+ and press F5.

**IMPORTANT**: The browser version has networking issues - the "Single Player" button may not work properly. Always use the desktop version for best experience!

### In Godot Editor

1. Open the project in Godot 4.2+
2. Press F5 to run the game
3. Click "Single Player" or use "Host Game" for multiplayer

### Browser Export (EXPERIMENTAL)

**WARNING**: The browser version currently has limitations with the Single Player button not working properly due to networking constraints. Use the desktop version instead.

If you want to try it anyway:
1. In Godot, go to Project > Export
2. Select "HTML5" preset
3. Click "Export Project"
4. Host the exported files on a web server
5. Open `index.html` in a browser

**Note**: For multiplayer to work in browser, you would need WebSocket/WebRTC implementation instead of ENet.

## Technical Details

- **Engine**: Godot 4.2
- **Network**: ENet peer-to-peer
- **Port**: 7777 (TCP/UDP)
- **Max Players**: 4

## File Structure

```
bug-catcher-game/
├── scenes/
│   ├── Main.tscn          # Main game scene
│   ├── Player.tscn        # Player character
│   ├── Spear.tscn         # Spear projectile
│   └── bugs/
│       ├── Ant.tscn       # Easy bug
│       ├── Fly.tscn       # Normal bug
│       ├── Bee.tscn       # Hard bug (grants spear)
│       └── Spider.tscn    # Very hard bug
├── scripts/
│   ├── Main.gd            # Main game logic
│   ├── Player.gd          # Player movement and actions
│   ├── Bug.gd             # Base bug behavior
│   ├── Spear.gd           # Spear projectile
│   ├── MultiplayerManager.gd  # Network management
│   └── UI.gd              # UI and menu
└── project.godot          # Project configuration
```

## Development Notes

The game uses Godot's built-in multiplayer system with RPCs for synchronization. The host acts as the server and is responsible for spawning bugs. All bug catching and ability usage is synchronized across all clients.

## Future Improvements

- Add more bug types with unique abilities
- Power-ups and environmental hazards
- Larger maps with obstacles
- Score leaderboard
- Sound effects and music
- Better graphics/sprites
