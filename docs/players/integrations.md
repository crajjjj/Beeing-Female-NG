# Mod Integrations & Patches

## Integration with Other Mods

### SexLab

Hooks orgasm events to add sperm. Supports both legacy SexLab and SexLab P+ (2.17.1+). Recognizes vaginal/anal/oral tags and Devious Devices keywords (chastity belts block insemination).

### OStim

Adds sperm on orgasm from OStim scenes. Requires OStim API 23+. Condom detection is supported. Both **player scenes** (via OStim's Fertility Mode compatibility event) and **NPC&harr;NPC scenes** are covered -- the latter includes OStim's own aggressive/NPC scenes and scenes started by [OStim NPCs - NPC Sex Lives Improved](https://www.nexusmods.com/skyrimspecialedition/mods/98163). NPC&harr;NPC conception obeys the same NPC-pregnancy settings as everything else (see [NPC Pregnancy](npc-pregnancy.md)); no extra toggle is required. As with the player, sperm is added when the **penetrating** actor climaxes in a vaginal action.

### Bathing in Skyrim

Bathing triggers sperm wash-out using the configured fluid wash-out chance.

### Ultimate Animated Potions NG

Beeing Female ships the bottle UAP NG puts in the hand while a BF potion is drunk, so the hand is no longer empty. UAP NG animates Contraception Fluid Low, Fertility Tonic and the Abortion Draught on its own. To animate Contraception Fluid Medium and High and Fertility Tonic Potent too, list them under `[AllowedPotions]` in `SKSE\Plugins\UAPNG.ini`. On UAP NG 2.9.0 or later, use their FormIDs:

```ini
[AllowedPotions]
0x38CB~BeeingFemale.esm
0x6E86~BeeingFemaleBasicAddOn.esp
0x6D551~BeeingFemale.esm
```

Older UAP NG versions read EditorIDs only, and those resolve only with powerofthree's Tweaks installed (its Load EditorIDs setting on):

```ini
[AllowedPotions]
_BF_ContraceptionMedium
_BF_ContraceptionHighest
_BF_FertilityTonicPotent
```

### Estrus Chaurus, Estrus Spider, Estrus Dwemer and Estrus Unified

A parasite pregnancy from the Estrus family takes over. On the woman's next cycle update Beeing Female notices it: a Beeing Female pregnancy she was carrying ends in a miscarriage, and her cycle (and its own belly scaling) is held in a "Pregnant by chaurus" state for as long as the Estrus pregnancy lasts. She cannot conceive during that time, and the effects of the phase she was in (cramps, ovulation pain and arousal, PMS, afterpains, fever, infection) are cleared. Once it is over, her cycle restarts with menstruation. The three legacy plugins are read through their forms; **Estrus Unified** (the merged mod with a DLL, 1.1+) is read through its API and behaves the same way. The MCM's Compatibility page shows which of the four was found (Estrus Unified only when its DLL answers too).

### Lacrima

With Lacrima 0.5.0 or newer installed, women cry in labor: with each early contraction (as hard as her grimace), through the push and each baby's delivery, easing off once the babies are born, and after a miscarriage. Beeing Female only sends Lacrima's own event, so nothing changes without Lacrima. Turn it off with **MCM > Settings > Tears (Lacrima)**.

## Optional Patches (FOMOD Installer)

The installer offers ready-made patches that hook other mods to Beeing Female. Select them only when you use the mod in question:

- **SPID item distribution** -- stocks vendors with BF's tampons, pads, contraception, and fertility tonics via Spell Perk Item Distributor. Strongly recommended; without it BF items have to be consoled in. Whether NPCs *personally carry* these items is governed solely by the MCM toggle **"NPCs are having relevant items"** (Settings page) -- before 3.5.13 this patch also seeded female NPCs directly, bypassing that toggle; see [NPCs keep getting items](troubleshooting.md#npcs-keep-getting-tampons-and-potions-with-item-distribution-turned-off) if you upgraded mid-save.
- **Fertility Adventures Redux** -- wires FAR's pregnancy quests, child-support storylines, and announcement dialogue to BF cycle events instead of Fertility Mode.
- **P.A.I.A** (base) -- adds the Beeing Female detection the base P.A.I.A animation mod is missing, so the pregnant idle plays from the 2nd trimester of a BF pregnancy. Requires the SE/OAR variant of P.A.I.A.
- **P.A.I.A Expansion** -- repoints the Expansion's trimester-aware idles, sit/sleep adjustments, and inflation poses onto BF's pregnancy tracking.
- **FMR-Immersive Effects** -- removes FMR-IE's Fertility Mode requirement and drives its stretchmark/areola overlays, morning sickness, cravings, fetal kicks, Braxton-Hicks, and lactation effects from BF pregnancy progress, including a gradual fade-out during recovery.
- **RS Children child actors** -- BF-born children use RS Children Overhaul's look, matching other children in your game.
- **Simple Children child actors** -- BF-born children of Nord, Imperial, Breton, and Redguard parents get Simple Children hair, eyes, head textures, and skin tones (three looks per sex and race); other races keep the default child. Requires Simple Children.
- **TK Children child actors** -- BF-born children of Nord, Imperial, Breton, and Redguard parents get TK Children hair, eyes, head textures, and face shapes (three looks per sex and race); other races keep the default child. Requires TK Children.
- **Creature child actors** -- species-matched offspring from creature impregnations (dog pup, falmer child, and so on).
- **SlaveTats Tattoo Packs** -- the womb-state and BabyTracker overlay textures used by the SlaveTats tattoo features. Shown and pre-selected only when SlaveTats is installed; skip it if you do not use SlaveTats. See [Tattoos (SlaveTats)](tattoos.md).

The three humanoid child actor packs (RS Children, Simple Children, TK Children) are an either-or choice: the installer offers one of them only, pre-selecting the one whose children overhaul it finds in your load order. Pick the pack when you start a playthrough, and reinstall Beeing Female without it if you later remove that overhaul.

!!! note
    Patches that integrate via the add-on framework (RS Children child actors, Simple Children child actors, TK Children child actors, creature child actors) install into `BeeingFemale/AddOn/`. Mod authors can find the technical details of each bundled patch in [Add-on Framework](../authors/add-on-framework.md).
