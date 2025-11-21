# ZZPetSummCheck

A modular plugin framework for real-time status monitoring, automated workflow management, and batch processing with comprehensive internationalization support.

## Technical Overview

ZZPetSummCheck is a  Lua plugin system built on a modular architecture that integrates with external framework APIs. The system implements event-driven state management, automated workflow orchestration, batch processing with adaptive timing, and a sophisticated message suppression system. It features comprehensive internationalization with multi-language support, per-character configuration persistence, and dynamic UI generation.

## Architecture

### Modular Plugin System
The project follows a strict modular architecture with clear separation of concerns:

- **Core Plugin Module** (`plugin.lua`) - Main orchestration, configuration management, and framework integration
- **Feed Workflow Module** (`feed.lua`) - Batch processing engine with adaptive timing and state tracking
- **Auto-Buy Module** (`auto_buy.lua`) - Automated purchasing system with shop validation and inventory management
- **Auto-Exchange Module** (`auto_exchange.lua`) - Dialog-based automation with state machine implementation
- **Message Suppression Module** (`core_suppression.lua`) - Centralized message filtering with time-based lifecycle management

### Plugin Framework Integration
- **ZZInfoBar Integration**: Implements plugin registration API with button templates, event handlers, and tooltip systems
- **Dynamic Module Loading**: Uses `pcall(dofile)` for safe module initialization with error handling
- **Configuration System**: Per-character settings with automatic default value initialization
- **Localization Framework**: Integration with ZZLibrary locale system for multi-language support

### Event-Driven Architecture

**Event Registration:**
- `PET_FRAME_UPDATE` - Pet state change notifications
- `PET_SUMMON_SUCCEED` - Summon operation completion
- `PET_RETURN_SUCCEED` - Return operation completion
- `PLAYER_PET_CHANGED` - Pet selection changes
- `STORE_OPEN` / `STORE_CLOSE` - Shop interaction events
- `SHOW_QUESTLIST` - Dialog system events

**Timer-Based Processing:**
- Periodic state updates (1-second intervals)
- Batch processing with configurable delays (0.05-second intervals)
- Adaptive suppression window adjustments
- Retry mechanisms with exponential backoff

## Core Components

### Main Plugin Module (`plugin.lua`)

**Namespace Organization:**
```lua
ZZPetSummCheck = {
    System = {},      -- Metadata and configuration
    Locales = {},     -- Localization data
    Locale = {},      -- Localization API
    Variables = {},   -- Runtime state
    Data = {},        -- Static data (level/experience tables)
    Tools = {},       -- Utility functions
    Details = {},     -- UI display configuration
    Settings = {},    -- Configuration schema
    Config = {},      -- Configuration application functions
    Core = {},        -- Core functionality modules
}
```

**Key Features:**
- **Configuration Schema**: Declarative settings definition with types (CheckButton, DropDown, EditBox, Action)
- **Dynamic Settings Application**: `Config.ApplyAll()` pattern for reactive configuration updates
- **Button Template System**: Reusable button definitions with event handlers, tooltips, and timers
- **Data Loading**: Lazy loading of experience tables from external data files
- **Module Initialization**: Safe module loading with error reporting

### Feed Workflow Module (`feed.lua`)

**Batch Processing Engine:**
- **Batch Size**: Configurable batch processing (default: 10 items per cycle)
- **Tick Interval**: 0.05-second processing intervals
- **Adaptive Suppression**: Dynamic message suppression window based on feed rate calculations
- **Session Management**: Multi-session tracking with continuation support

**State Management:**
```lua
PendingFeed = {
    slot = number,              -- Target slot identifier
    total = number,             -- Total items to process
    remaining = number,          -- Items remaining
    fedTotal = number,          -- Successfully processed count
    feedItemName = string,       -- Item identifier
    suppressUntil = number,     -- Message suppression deadline
    config = table,             -- Feed configuration
    sessionTotal = number,      -- Session-wide total
    isContinuation = boolean,   -- Continuation flag
}
```

**Feed Configuration System:**
- **Config-Driven Processing**: Item configurations with metadata (itemId, trainingPerItem, warningLocale, summaryLocale)
- **Multiple Feed Types**: Support for Miller Cakes, Gold Eggs, and Power Potions
- **Training Cap Validation**: Automatic detection and warning for training point overflow
- **Inventory Resolution**: Dynamic item name resolution from inventory scanning

**Adaptive Suppression Algorithm:**
```lua
-- Calculates feed rate and projects remaining time
local feedRate = fedTotal / elapsed
local remainingTime = remainingItems / feedRate
local projected = remainingTime * 1.5
job.suppressUntil = nowTime + projected
```

### Auto-Buy Module (`auto_buy.lua`)

**Automated Purchasing System:**
- **Shop Validation**: Pet store detection via item ID scanning
- **Inventory Management**: Automatic restocking to target stack sizes (99 items)
- **Retry Mechanism**: Configurable retry attempts (max 3) with error handling
- **Event-Driven Activation**: Automatic triggering on shop open events

**Purchase Workflow:**
1. Shop validation (checks for pet food items)
2. Inventory scanning (current stock levels)
3. Purchase calculation (target stack size - current count)
4. Batch purchasing (99-item stacks)
5. Retry on failure with exponential backoff

**Item Identification:**
- Multiple link parsing strategies (hexadecimal, decimal)
- Fallback mechanisms for different link formats
- Error handling with `pcall` for safe API calls

### Auto-Exchange Module (`auto_exchange.lua`)

**Dialog Automation System:**
- **State Machine**: Phase-based dialog navigation (phase 0 → 1 → 0)
- **NPC Detection**: Multiple unit checking strategies (npc, questnpctarget, target)
- **Name Matching**: Normalized string matching for NPC identification
- **Event Hooking**: Function hooking for dialog event interception

**State Management:**
```lua
AutoExchange.state = {
    phase = 0,           -- Current dialog phase
    lastHandled = 0,     -- Timestamp of last operation
}
```

**Hook Implementation:**
- Original function preservation for restoration
- Event consumption pattern (returns `true` to consume event)
- Frame lifecycle hooks (hide event triggers state reset)

### Message Suppression Module (`core_suppression.lua`)

**Centralized Message Filtering:**
- **Dual Hook System**: Separate hooks for chat messages and warning frames
- **Time-Based Lifecycle**: Automatic hook cleanup after suppression period
- **Matcher System**: Configurable pattern matching for message filtering
- **Manual Extension**: API for extending suppression windows dynamically

**Suppression State:**
```lua
state = {
    hooksActive = boolean,      -- Hook activation status
    chatHook = function,        -- Original chat handler
    warningHook = function,    -- Original warning handler
    suppressedUntil = number,  -- Suppression deadline
    cancelTime = number,       -- Cancellation timestamp
}
```

**Matcher Configuration:**
- Chat message matchers (success/failure notifications)
- Warning message matchers (status warnings)
- Exact string matching with `string.find(..., 1, true)`

## Technical Implementation Details

### Internationalization System

**Multi-Language Support:**
- Base locale (BASE.lua) with fallback mechanism
- Language-specific files (DE, EN, ES, FR, IT, PL, PT)
- Dynamic locale loading via ZZLibrary integration
- Locale key resolution with fallback to key name

**Locale API:**
```lua
function Locale.Get(key)
    return Plugin.Locales[key] or key
end
```

### Configuration Management

**Per-Character Persistence:**
- `SaveVariablesPerCharacter("ZZPetSummCheck_Config")` for isolated settings
- Automatic default value initialization
- Configuration validation and type checking
- Reactive configuration application system

**Settings Schema:**
```lua
Settings = {
    {
        Name = "SettingName",
        Default = value,
        Type = "CheckButton|DropDown|EditBox|Action",
        Items = {},  -- For DropDown
        Click = function,  -- For Action
    }
}
```

### Error Handling

**Safe Module Loading:**
```lua
local ok, result = pcall(dofile, modulePath)
if not ok then
    Lib.Print(string.format("Failed to load: %s", result), System, true)
end
```

**API Call Protection:**
- `pcall` wrapper for all external API calls
- Graceful degradation on API unavailability
- Error reporting via framework logging system

### Performance Optimizations

**Local Variable Caching:**
```lua
local string = string
local tonumber = tonumber
local math = math
local pairs = pairs
```

**Efficient String Operations:**
- Pattern matching with exact string matching where possible
- String normalization for comparison operations
- Escape sequence handling for special characters

**Timer Management:**
- Centralized timer key system for cleanup
- Timer removal before re-registration
- Configurable delays for batch processing

### Data Management

**Experience Table Loading:**
- Lazy loading from external data file (`data/lvl_exp.lua`)
- Caching in module-level table
- Fallback to empty table on load failure

**Item Count Tracking:**
- Real-time inventory scanning
- Tooltip-based count caching
- Fallback mechanisms for API lag

## Module Communication Patterns

### Inter-Module Communication
- **Shared Namespace**: `Plugin.Core` for cross-module APIs
- **Event Broadcasting**: Timer-based state synchronization
- **Configuration Sharing**: Centralized configuration object
- **State Sharing**: `Variables` table for runtime state

### Framework Integration
- **Plugin Registration**: `ZZIB.Plugins.Add()` for framework integration
- **Button Application**: `ZZIB.Tools.ApplyButtonActive()` for UI generation
- **Dropdown System**: `awsmDropdown` integration for menu generation
- **Tooltip System**: Framework tooltip API integration

## File Structure

```
ZZPetSummCheck/
├── plugin.lua                 # Main plugin module
├── feed.lua                   # Batch processing engine
├── auto_buy.lua               # Automated purchasing system
├── auto_exchange.lua          # Dialog automation
├── core_suppression.lua       # Message suppression system
├── project.toc                # Addon manifest
├── locales/                   # Internationalization files
│   ├── BASE.lua
│   ├── DE.lua
│   ├── EN.lua
│   └── [ES, FR, IT, PL, PT].lua
├── data/                      # Static data files
│   └── lvl_exp.lua           # Experience table
├── graphics/                  # UI assets
│   └── [icon files]
└── icon_sel/                 # Icon selection system
    ├── icon_data.lua
    ├── icon_menu.lua
    └── icon_menu.xml
```

## Dependencies

**Required Frameworks:**
- ZZInfoBar (minimum build: 20140409164507) - Plugin framework
- ZZLibrary - Utility library and localization system
- awsmDropdown - Dropdown menu system

**Framework APIs Used:**
- Button template system
- Event registration and handling
- Timer management
- Configuration persistence
- Localization system
- Tooltip generation

## Design Patterns

### Module Pattern
- Self-contained modules with explicit exports
- Namespace isolation
- Dependency injection via shared `Plugin` object

### State Machine Pattern
- Phase-based state transitions (auto-exchange)
- State validation before transitions
- State reset on error conditions

### Observer Pattern
- Event-driven updates
- Timer-based polling for state changes
- Reactive configuration application

### Strategy Pattern
- Configurable feed strategies (Miller, GoldEgg, PowerPotion)
- Pluggable matcher systems
- Multiple item identification strategies

## Version

**Current Version:** 1.0.0  
**Authors:** Xcalmx, Yuukaa96

## License

MIT License (except `icon_sel/` directory - all rights reserved)  
See `LICENSE.txt` for details

