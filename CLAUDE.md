# Beeing Female NG

Skyrim SE mod: female reproductive cycle simulation with pregnancy, birth, and child actor management. Hybrid SKSE C++ plugin + Papyrus script system built on CommonLibSSE-NG.

## Build

```sh
# C++ plugin (xmake 3.0+, MSVC v143, CommonLibSSE-NG v7 alandtse fork)
xmake f -m release && xmake        # -> dist/Core/skse/plugins/BeeingFemale.dll

# Papyrus scripts (Skyrim SE compiler)
# Project file: skyrimse.ppj
# Sources: dist/Core/source/scripts/*.psc -> dist/Core/scripts/*.pex
```

## Bumping the Version

Three files must be updated together — always keep them in sync:

1. **`dist/Core/BeeingFemale/Version/0 Beeing Female version.ini`** — primary version source read at runtime by `FWVersion.psc`:
   - `BF_Version` — human-readable string shown in MCM (e.g. `3.4.2`)
   - `BF_VersionInt` — integer form, digits only, no dots (e.g. `30402` for 3.4.2)
   - `BF_VersionMCM` — increment only when MCM property layout changes (save-compat boundary)
   - `BF_VersionNative` — increment only when the C++ plugin API changes
   - `BF_VersionAnimation` — increment only when animation requirements change

2. **`dist/fomod/info.xml`** — FOMOD installer version displayed in mod managers. Update `<Version>` to match `BF_Version`.

3. **`dist/fomod/ModuleConfig.xml`** — `<moduleName>Beeing Female NG X.Y.Z</moduleName>`, the title shown at the top of the installer. Update to match `BF_Version`.
   The `<plugin name="...">` entries for the Fertility Adventures Redux and FMR-Immersive Effects patches also carry the **upstream** mod version each patch is built against (`(for FAR 1.0.2)`, `(for FMR-IE 1.0.0-b.2)`), repeated at the start of their `<description>`. Those track the upstream mods, not `BF_Version` — update them only when a patch is rebased onto a new upstream release.

For a normal bugfix release, only `BF_Version` and `BF_VersionInt` change. The other fields change only when their respective subsystems have breaking changes.

## Documentation Site (MkDocs / GitHub Pages)

The repo publishes a docs site to GitHub Pages via [.github/workflows/docs.yml](.github/workflows/docs.yml). Config: [mkdocs.yml](mkdocs.yml) (Material theme).

The `docs/` folder is the **authoritative, standalone source** for the site — a multi-page structure split by audience:
- `docs/index.md` — landing page linking the two tracks.
- `docs/players/*.md` — the player-facing guide (getting-started, troubleshooting, cycle-and-conception, pregnancy-and-birth, children, hud-widgets, tattoos, npc-pregnancy, couples-import, integrations, mcm-reference).
- `docs/authors/*.md` — the mod-author / patcher guide (overview, add-on-framework, modevents, state-data, pregnancy-ranks, item-slots, building).

`README.md` and `USER_GUIDE.md` are **not** mirrored copies anymore: README is a slim overview that links to the site, and USER_GUIDE is a pointer. Edit the relevant `docs/` page directly; do not re-sync content into the root files. The `nav:` in `mkdocs.yml` must list every page. The CI build runs `mkdocs build --strict`, so broken cross-page links (or pages missing from `nav`) will fail the deploy — use relative `.md` links (e.g. `../authors/state-data.md#anchor`).

## Important: CK-Filled Properties

Script properties filled via the Creation Kit (CK) in the ESP/ESM must NOT be removed from `.psc` files even if unused in code. Removing them breaks the form binding. To clean up, you must also clear the property in the ESP. When in doubt, leave them as dead weight.

## Papyrus Language Notes

### Reserved keywords (case-insensitive, cannot be used as identifiers)
`As`, `Auto`, `AutoReadOnly`, `Bool`, `Else`, `ElseIf`, `EndEvent`, `EndFunction`, `EndIf`, `EndProperty`, `EndState`, `EndWhile`, `Event`, `Extends`, `False`, `Float`, `Function`, `Global`, `If`, `Import`, `Int`, `Length`, `Native`, `New`, `None`, `Parent`, `Property`, `Return`, `ScriptName`, `Self`, `State`, `String`, `True`, `While`

### Control flow
- No `break` or `continue` -- use flags (`sa = 0`) or early `return` to exit loops.
- Only `if/elseif/else/endif` and `while/endwhile`. No for-loops, switch, or do-while.
- Logical `||` and `&&` short-circuit.

### Variables & types
- Five base types: `Bool`, `Int`, `Float`, `String`, plus object references and arrays.
- Value types (Bool/Int/Float/String) are copied on assignment. Objects/arrays are by reference.
- Variables inside `while` loops persist across iterations (NOT reset each iteration). Always initialize explicitly.
- Script-level variables can only be initialized with literals, not expressions. Function-level can use expressions.
- Division by zero and modulus by zero produce undefined results (engine logs error).

### Arrays
- Max 128 elements. Size must be an integer literal (`new int[128]`), not a variable.
- `array[i] += 5` does NOT compile -- use `array[i] = array[i] + 5`.
- No arrays of arrays. Arrays are passed/assigned by reference.
- String comparison is **case-insensitive** everywhere: `==`/`!=` (the engine interns strings in a case-insensitive pool, so `"MyString" == "mYsTrInG"` is true), as well as `Find()`/`RFind()` and the SKSE string functions. Don't write case-normalizing wrappers for `==`.

### Properties & optional mod dependencies
- Global/static function calls (e.g. `SlaveTats.simple_add_tattoo(...)`) resolve lazily at call time, not script load. Safe to reference optional mods if guarded by `Game.GetModByName()`.
- Properties typed to external scripts (e.g. `SexLabFramework Property SexLab Auto`) resolve at script load -- the type must exist or the script fails to load entirely.
- Auto property getters/setters are external calls in threading context.

### States
- Script can be in only one state at a time. `GotoState("")` returns to empty state.
- State function signatures must exactly match the empty-state definition.
- Call `GotoState()` BEFORE external calls, not after (threading safety).
- State transitions fire `OnEndState()` → change → `OnBeginState()`.
- **At most 127 named states per script** (the VM's `namedStateCount` is 7 bits). Over that the engine rejects the whole script at link time: the Papyrus log says "overflowed the named state count field(s) while linking. The class is marked as invalid", every property read on it fails, and loading a save can crash. `FWSystemConfig` reached 128 in the first 3.6.13 build and is at 125 since the fix: give a new MCM option an option ID handled in `OptionIdSelect` / `OptionIdDefault` / `OptionIdHighlight`, not an `*OptionST` state. After compiling, run `python tools/pex_limits.py` (exit code 1 when a script is over a limit).

### Threading
- Only one thread can run a script instance at a time. Any external call (including `Debug.Trace()`, property access on other objects) unlocks the script, allowing other threads in.
- After an external call returns, local assumptions about script state may be stale.
- Internal operations (own variables, own properties, array ops) do NOT unlock.

### Misc gotchas
- `GetAnimationVariableInt()` only works on actors with loaded 3D in third-person view.
- Compiler does not check all code paths for return values -- missing returns cause undefined behavior.
- `parent.FunctionName()` calls one level up, not necessarily the base definition.
- Unary minus can misbehave without spaces: write `x = y - 1` not `x = y-1`.

## Code Conventions

- Keep UTF-16 LE BOM encoding for translation files (`dist/Core/Interface/translations/`).
- Keep edits ASCII unless the file already contains non-ASCII.
- `SSEEDIT_locations/` is reference only -- do not compile or import.
- StorageUtil keys use `FW.` prefix. Global lists use `none` as the actor arg.

## Project Structure

```
src/                            C++ SKSE plugin (CommonLibSSE-NG)
dist/Core/
  source/scripts/               71 Papyrus source files (.psc)
  scripts/                      Compiled bytecode (.pex)
  BeeingFemale.esm              Main ESP plugin (quests, forms, factions)
  BeeingFemale/
    AddOn/                      INI add-ons (race, actor, cme, misc, global)
    Couples/                    JSON couple data for import
    HUD/                        Widget layout profiles (default.ini, etc.)
    Names/                      Baby name databases
    Profile/                    Player settings snapshots
  Interface/translations/       Localized strings (20+ languages)
  skse/plugins/                 Compiled .dll output
lib/commonlibsse-ng/            SKSE framework (submodule)
```

## Core Systems & Code Paths

### 1. Game Load / Initialization

Entry: `FWPlayerAlias.OnPlayerLoadGame()` -> `FWSystem.OnGameLoad()`
- `FWAddOnManager.OnGameLoad()` hashes `AddOn/` dir, reloads INIs if changed
- Applies MCM defaults, initializes player/male tracking
- Registers for game-time update events

C++ entry: `main.cpp:SKSEPluginLoad()` -> registers Papyrus native functions, cosave ID `BF10`

### 2. Female Cycle State Machine (`FWAbilityBeeingFemale`)

The core loop. An ActiveMagicEffect on each tracked female that ticks via `OnUpdateGameTime()`.

**States (0-8):**
| State | Name | What Happens |
|-------|------|-------------|
| 0 | Follicular | Early cycle, low fertility |
| 1 | Ovulation | Peak fertility window |
| 2 | Luteal | Post-ovulation |
| 3 | Menstruation | Bleeding, hygiene items, PMS chance |
| 4-6 | Trimester 1-3 | Pregnancy progression, belly/breast scaling, pain |
| 7 | Labor Pains | Multi-stage birth process |
| 8 | Replenish | Post-birth recovery |

Each tick: check duration elapsed -> advance state if done -> apply pain/effects -> update StorageUtil -> refresh widgets.

### 3. Sperm & Impregnation (`FWController`)

Central API for conception logic.

**Flow:** External event (SexLab/OStim orgasm, manual spell) -> `AddSperm` -> sperm stored per-actor with donor/amount/timestamp -> `ActiveSpermImpregnation()` checks fertility window + contraception + conception rate -> on success: creates `FW.ChildFather` entries, emits `BeeingFemaleConception` event, transitions to state 4.

**Sperm lifecycle:** stored amounts degrade over time; water/bathing accelerates washout.

### 4. Pregnancy & Birth

**Pregnancy:** 3 trimesters with progressive belly/breast scaling, baby health tracking (0-100), combat damage to unborn.

**Birth flow:** State 7 -> multi-stage labor (Vorwehen/Eroffnungswehen/Presswehen/Nachwehen) -> `GiveBirth()` -> spawns `FWChildActor` instances -> updates `FW.Babys` global list -> emits `BeeingFemaleLabor` event -> state 8 recovery.

**Abortus:** Miscarriage system triggered by low baby health. States 0-6 (none through stillbirth).

### 5. Child Actor System (`FWChildActor`, `FWChildActorBase`)

Born children as interactive NPCs with:
- Dynamic scaling / growth over configurable time
- 20+ dialogue scripts (`FW_ChildDial*.psc`) for commands (follow, wait, go home, etc.)
- Race inheritance from father, sex determination
- HearthFires adoption faction support

### 6. Add-On Framework (`FWAddOnManager`)

INI-driven extensibility without script editing.
- **Race add-ons** (`FWAddOn_Race`): per-race duration/scale/pain overrides
- **Actor add-ons** (`FWAddOn_Actor`): per-NPC overrides (same knobs as race)
- **CME add-ons** (`FWAddOn_CycleMagicEffect`): assign spells to cycle states
- **Misc add-ons** (`FWAddOn_Misc`): integration hooks (SexLab, OStim, camera, etc.)

Event hooks: `OnGiveBirthStart/End`, `OnLaborPain`, `OnBabySpawn`, `OnMagicEffectApply`

Scene check (3.6.13): `FWAddOn_Misc.IsActorInScene(actor)`, OR-ed over every misc add-on by `FWAddOnManager.IsActorInScene`. `GiveBirth` waits on it inside the DHLP wait (one loop, same ~15 min cap); the water break and `castAbortus` skip `LockPlayer` and the bleedout animation while it is true; `ShouldAutoEquipHygiene` uses it too. `BFA_ssl` answers with `SexLab.FindActorController` behind the animating-faction test, never the faction alone: its own `OnGiveBirthStart` puts the mother in that faction for the birth. `BFA_Ostim` asks `OStim.IsActorActive`.

### 7. Integration Layer

- **SexLab** (`BFA_ssl.psc`): hooks orgasm events, Devious Devices awareness, hentairim tag support
- **OStim** (`BFA_Ostim.psc`): API 23+ with NG thread events, condom detection
- **Bathing in Skyrim** (`BFA_BathingInSkyrim.psc`): hygiene/washout interaction
- **PCBirth** (3.6.10+, optional, `PCB_Childbirth.esp` + `PCBirthInput.dll`): the PLAYER's birth plays as PCBirth's scene instead of the lay-down animation (`FWController.PlayPCBirthScenes`, called from `GiveBirth`; twins = two single scenes, 3+ children = its triple scene). BF's children are spawned after the scene, without waits or a second round of pain, and PCBirth's own newborn items are removed. `FWPCBirth.psc` is the bridge and the ONLY script typed against `PCB_Controller`; the install check is `FWSystem.IsPCBirthInstalled()`, outside the bridge on purpose (a script that does not link cannot answer). `CheckOtherMods` switches PCBirth's own pregnancy system off on every load. PCBirth ships no source: the controller header is a machine-local ppj import (`mods\build\PCBirth 1.0\Scripts\Source\PCB_Controller.psc`), never a repo file, and its `.pex` must never ship. A scene that ends in under 12 s counts as not played (PCBirth aborts after 8 s when its animations were never generated) and falls back to the built-in birth.
- **Estrus family** (`FWSystem.CheckOtherMods`, `IsActorPregnantBy*`, the three `Pregnant*_State`s in `FWAbilityBeeingFemale`): the legacy EstrusChaurus / EstrusSpider / EstrusDwemer plugins by form; **Estrus Unified** (3.6.5+) through `EstrusUnifiedAPI` (native, its DLL: `IsReady`, `GetPregnancyType` 1 chaurus / 2 spider / 3 dwemer), checked first in those three functions, so it rides the same tick and states. Detection needs `SKSE.GetPluginVersion("EstrusUnified") != -1` before any API call (its doc's rule) and is assigned once from a local (`IsReady` unlocks FWSystem). Its `OnEstrusUnifiedPregnancyChanged` event is deliberately unused: a review of a first version that relayed it found it re-enters the Pregnant*_States mid-scene (`OnBeginState` can `castAbortus`) and races the tick. Those states' `OnBeginState` itself bounces out through `changeState` -> `InitState` -> `GoToState`, so entry takes two ticks; that is old behaviour, untouched. The API header is a machine-local ppj import of the extracted Estrus Unified source (`mods\build\Estrus Unified 1.1\Scripts\Source`, imported LAST: that folder also carries SkyUI / DD / SLIF copies and the first import wins), never a repo file.

### 8. HUD Widget System

SkyUI-based widgets backed by `BeeingFemaleWidget.swf`:
- `FWStateWidget` -- cycle/pregnancy phase display
- `FWBabyHealthWidget` -- pregnancy chance or unborn health
- `FWContraceptionWidget` -- contraception level/countdown
- `FWPantyWidget` -- menstrual hygiene reminder
- `FWProgressWidget` -- loading/scanning progress
- `FWCoupleWidget` -- debug couple editor
- `FWWidgetController` -- hotkey orchestrator (tap/hold behaviors)

Profiles in `BeeingFemale/HUD/*.ini`, timing in Global Settings INI.

### 9. MCM Configuration (`FWSystemConfig`)

10 pages: Settings, Cycle, Pregnancy, Impregnate, Male, Children, AddOn, Info, Cheat, System. All settings stored as SKSE-persistent properties. Near the engine's 127 named-state limit: new options use option IDs, not states (see [States](#states)).

### 10. PMS Effects

10 variant scripts (`BFA_AbilityEffectPMS*.psc`): SexHurt, Algesic, Headache, Lassitude, Depressive, Powerless, Destructive, Faint, Disqualify, HustleBustle. Chance-based during menstruation.

## Key Scripts by Role

| Script | Role |
|--------|------|
| `FWSystem.psc` | Main quest framework, event orchestration |
| `FWController.psc` | Impregnation, conception, state management API |
| `FWAbilityBeeingFemale.psc` | Female cycle state machine (the core loop) |
| `FWAbilityBeeingMale.psc` | Male virility tracking |
| `FWSystemConfig.psc` | MCM configuration (largest script ~6900 lines) |
| `FWAddOnManager.psc` | Add-on discovery, loading, caching |
| `FWChildActor.psc` | Born child actor behavior |
| `FWSaveLoad.psc` | Cosave serialization |
| `BF_Test.psc` | Console test harness (`Hidden`, global functions), exposed through ConsoleUtil Extended by `dist/Core/skse/CustomConsole/BF_Test.yaml`, alias `bftest`: `status`, `start [1]` / `stop` (menstrual blood), `phase 0-3`, `impregnate [n]` (`ImpregnateA` with the MCM cheat's fathers), `trimester 1-3`, `birth` (labor + `GiveBirth`, the MCM cheat's path). Targets the console-selected actor, else the crosshair actor, else the player. YAML arg order = parameter order; never print a `%` (CUE formats it) |

## C++ Native Functions (`src/`)

| Module | Purpose |
|--------|---------|
| `FWUtility.cpp` | File I/O, INI read/write, string ops, form resolution |
| `FWSystem.cpp` | Minimal stubs (most logic moved to Papyrus) |
| `FWChildActor.cpp` | Child actor native bindings |
| `FWChildEnchant.cpp` | Enchantment helpers |
| `FWTextContents.cpp` | Localized string fetching |

## Mod Events API

**Listens for:** `BeeingFemale` command event with string commands: `AddSperm`, `AddContraception`, `WashOutSperm`, `ChangeState`, `DamageBaby`, `HealBaby`, `CheckAbortus`, etc.

**Emits:** `BeeingFemaleConception(Mother, ChildCount, Father0-2)`, `BeeingFemaleLabor(Mother, ChildCount, Father0-2)`

**Sends to Lacrima (3.6.13+):** `Lacrima_Cry` on the woman (strArg seconds, numArg intensity) from `FWSystem.Tears`: early-labor contractions (`FWLaborPainsBase`), the push and each baby (`FWController.GiveBirth`), a miscarriage (`FWAbilityBeeingFemale`). No compile or load dependency; MCM Settings toggle `LacrimaTears` (JSON `GENERAL_LacrimaTears`).

## StorageUtil Keys (prefix `FW.`)

**Per-actor (mother):** `CurrentState`, `StateEnterTime`, `NumChilds`, `UnbornHealth`, `ChildFather`/`ChildFatherRace` (FormList), `SpermName`/`SpermAmount`/`SpermTime`/`SpermRace`, `Contraception`, `Abortus`, `Flags`

**Global:** `FW.SavedNPCs` (tracked females), `FW.Babys` (born children)

## Actor Unloading & Creature Fathers

Skyrim unloads actors when the player leaves their cell grid. Creature actors (dogs, horses, falmers) encountered during sex scenes will typically unload before the default sperm duration (2 game days) expires. When this happens, `StorageUtil.FormListGet("FW.SpermName")` returns None for that donor.

**Mitigations:**
- `FW.SpermRace` mirror stores the donor's race at AddSperm time, persisting across unloads.
- `FW.ChildFatherRace` stores the father's race at conception time via `AddChildFather`.
- Sperm entries with None actors are preserved (not deleted) until expired.
- `AddChildFather` accepts None fathers and uses the stored `FW.SpermRace` as fallback.
- Do NOT delete sperm entries just because the actor reference is None — the sperm data (time, amount, race) is still valid.
