# ScriptLoader V2

Clean modular Roblox script loader with metatable-powered environment.

## Quick Start

```luau
-- Load via HTTP
loadstring(game:HttpGet("PATH/TO/src/init.luau"))()

-- Access services via GG (auto-cached, no repeated GetService calls)
local Players = GG.Players        -- Auto-fetched from game:GetService("Players")
local Workspace = GG.Workspace    -- Auto-fetched from game:GetService("Workspace")

-- Your code here
GG.Notify("ScriptLoader V2", "Loaded!", 5)
```

## Metatable Magic

The `GG` environment uses metatables for smart service access:

```luau
-- Writing to GG stores locally (NO service calls)
GG.MyValue = "cached"  -- Fast, no game:GetService()

-- Reading from GG tries local first, then falls back to services
local Players = GG.Players  -- First access: calls game:GetService()
-- ... later ...
local Players2 = GG.Players  -- Second access: cached, no call!
```

### Priority (Read)
1. GG table (cached values)
2. `game:GetService(key)` (auto-fetched and cached)
3. `_G[key]` (fallback)
4. `getgenv()[key]` (fallback)

### Behavior (Write)
1. Store in GG with `rawset()` (fast)
2. Sync to `_G` for global access
3. Never calls `game:GetService()` (write-only)

## Project Structure

```
ScriptLoader/
├── src/
│   ├── init.luau       # Main entry point
│   ├── core/           # Core systems
│   │   ├── env.luau
│   │   ├── metatable.luau
│   │   ├── preload.luau
│   │   └── utils.luau
│   └── modules/        # Feature modules
│       ├── files.luau
│       ├── http.luau
│       ├── movement.luau
│       └── toolspawner.luau
├── templates/          # Usage templates
│   └── basic.luau
├── examples/           # Integration examples
│   └── fluent_example.luau
├── archive/            # Old versions (V1, VapeVoidware)
└── README.md
```

## Configuration

```luau
-- Set before loading
LoaderSettings = {
    AutoLoadModules = {"Files", "Http", "Movement"},
    Debug = false,
    AllowKickWithError = false,
}
```

## Module API

```luau
-- Register a module
GG.Preload.Register("MyModule", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        return { myFunction = function() print("Hello!") end }
    end
})

-- Load on demand
local MyMod = GG.Preload.Load("MyModule")
```

## Service Aliases (via Metatable)

| Access | Service |
|--------|---------|
| `GG.Players` | Players |
| `GG.Workspace` | Workspace |
| `GG.ReplicatedStorage` | ReplicatedStorage |
| `GG.RunService` | RunService |
| Any service name | Auto-fetched via `game:GetService()` |

## Executor Support

Requires executor with:
- `getgenv` / `_G`
- `task` library
- Basic file I/O (optional)

## License

MIT License

## Credits

- **ScriptLoader V2** by MaouStan
- Inspired by SSL-VulnX M.lua pattern
