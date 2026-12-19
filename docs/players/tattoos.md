# Tattoos (SlaveTats)

If SlaveTats is installed, four optional tattoo features are available (enable in MCM under Children). The tattoo packs themselves -- **BabyTracker** for the first two, **BF Womb tattoo** for the womb state and **BF Menstruation** for the menstruation tattoo -- are an optional component in the FOMOD installer (the **SlaveTats Tattoo Packs** step, shown and pre-selected only when `SlaveTats.esp` is active). Re-run the installer and tick it if you skipped it.

!!! note "Register the packs in SlaveTats"
    After installing the tattoo packs, **classic SlaveTats** has to register them before Beeing Female can apply them. Open the SlaveTats MCM once so it re-scans its JSON definitions and picks up the **BF Womb**, **BF Menstruation** and **BabyTracker** packs -- if the overlays never appear, this is almost always why. **SlaveTats NG** registers new packs automatically, so you can skip this step.

## Baby Tracker Tattoos

Shows tally marks for total babies born. Uses denominations (1, 2, 3, 4, 8, 12) to compose the count. Updates after each birth and when toggling the MCM option.

| 1 | 2 | 3 | 4 | 8 | 12 |
|:--:|:--:|:--:|:--:|:--:|:--:|
| ![1 baby](../assets/tattoos/tracker-1.png) | ![2 babies](../assets/tattoos/tracker-2.png) | ![3 babies](../assets/tattoos/tracker-3.png) | ![4 babies](../assets/tattoos/tracker-4.png) | ![8 babies](../assets/tattoos/tracker-8.png) | ![12 babies](../assets/tattoos/tracker-12.png) |

## Semen Circle Tattoo

Shows a circle tattoo when viable sperm is present. Two variants:

- **Regular circle** -- sperm is inside but not during fertile window
- **Hearts circle** -- sperm is inside during ovulation (conception possible)

The tattoo automatically clears when all sperm expires or is washed out.

| Regular circle | Hearts circle |
|:--:|:--:|
| ![Regular semen circle](../assets/tattoos/circle-regular.png){ width="170" } | ![Hearts semen circle](../assets/tattoos/circle-hearts.png){ width="170" } |

## Womb State Tattoo

A single womb-diagram tattoo that mirrors the full reproductive state and updates as it changes:

- **Baseline / Ovulation** -- empty womb, with the ovulation variant during the fertile window
- **Semen fill levels** -- the womb fills as more sperm accumulates (separate art for normal and ovulation phases)
- **Fertilization** -- shown for the first day after conception
- **Pregnancy phases 1-3** -- one image per trimester; from the second trimester, twins/triplets/quadruplets get their own art
- **Birth** -- during labor, then back to baseline after recovery

| Baseline | Ovulation | Semen fill |
|:--:|:--:|:--:|
| ![Baseline womb](../assets/tattoos/womb-normal.png){ width="150" } | ![Ovulation](../assets/tattoos/womb-ovulation.png){ width="150" } | ![Semen fill](../assets/tattoos/womb-semen-full.png){ width="150" } |
| **Fertilization** | **Pregnancy 1** | **Pregnancy 2** |
| ![Fertilization](../assets/tattoos/womb-fertilization.png){ width="150" } | ![Pregnancy phase 1](../assets/tattoos/womb-phase1.png){ width="150" } | ![Pregnancy phase 2](../assets/tattoos/womb-phase2.png){ width="150" } |
| **Pregnancy 3** | **Twins** | **Triplets** |
| ![Pregnancy phase 3](../assets/tattoos/womb-phase3.png){ width="150" } | ![Twins](../assets/tattoos/womb-twins.png){ width="150" } | ![Triplets](../assets/tattoos/womb-triplets.png){ width="150" } |
| **Quadruplets** | **Birth** | |
| ![Quadruplets](../assets/tattoos/womb-quads.png){ width="150" } | ![Birth](../assets/tattoos/womb-birth.png){ width="150" } | |

Exactly one tattoo from the set is shown at a time, and it updates on every cycle tick. **Player only by default.** Because it re-applies on every cycle/semen change, broadcasting it to tracked NPCs is expensive (and the belly overlay is rarely visible on clothed actors), so it is gated behind an INI opt-in: set `Global_WombTattooNPCs=true` in `Default Global Settings.ini` (and enable that add-on) to extend it to tracked female NPCs. If you later turn the option off, press **Refresh Tattoos** (MCM → Children) once to strip the womb overlay back off any NPCs that still have it.

## Menstruation Tattoo

A blood splatter at the vulva, shown together with the menstrual blood effect (the blood shader the cycle casts during menstruation, see [Cycle & Conception](cycle-and-conception.md)). It goes on when the blood starts and comes off with it: at the end of the period, when she swims, when a fresh pad or tampon goes on, or when she becomes pregnant. Bleeding after a birth or a miscarriage shows it too; that blood ends with her recovery.

It follows the blood on every woman who shows it, NPCs included. That costs one SlaveTats update when the blood starts and one when it ends, not one per cycle tick. With the MCM **Menstrual blood** option off there is no blood, so there is no tattoo either.

It is on by default. Turn it off with **MCM > Children > Menstruation Tattoo (SlaveTats)**.

SlaveTats keeps its list of installed tattoos in your save and only refreshes it from its own MCM (**Add/remove tattoos**). When Beeing Female needs one of its tattoos that the list is missing, for example the Menstruation Tattoo on a save from before 3.6.13, it has SlaveTats rebuild the list once, so you do not have to.

## UBE Bodies

UBE bodies have their own texture layout, so the stock tattoos land in the wrong place on them. Beeing Female ships a converted copy of every tattoo above: the installer's **UBE tattoo copies** option, on the page after the tattoo packs, which is ticked for you when `UBE_AllRace.esp` is in your load order. With it installed, Beeing Female puts the copy on every woman of a UBE race, the player and NPCs alike; everyone else keeps the stock tattoo.

Planning to add UBE later? Tick **UBE tattoo copies** anyway: the copies do nothing until a UBE character uses them. If you installed without them, reinstall Beeing Female and tick the option. A tattoo that was already on a UBE character before the copies were there switches over the next time it changes. Press **Refresh Tattoos** to switch the player's at once.

Beeing Female's blood, milk and wash-out effects are painted for the CBBE body; on a UBE body they would land in the wrong place (the blood under her left breast, the milk on her waist), so Beeing Female switches them off on her. So with the UBE copies installed, a UBE woman gets the **Menstruation Tattoo** whenever she bleeds, even with its MCM option off: on her it is the only visible blood. Her copy also carries the trickles down the inner thighs that the blood effect draws on a CBBE body. Without the copies she never gets it, since the stock texture would land on her shoulder. With the **Menstrual blood** option off nobody gets it.

## Removing the Tattoos

Turn the corresponding toggle(s) off in **MCM → Children** -- the overlay is stripped from the player immediately. If one lingers anyway, or **keeps coming back after loading a save**, press **Refresh Tattoos** once with the toggles off: the button re-syncs everything in both directions, re-applying enabled families and force-removing every tattoo Beeing Female has ever applied for disabled ones (including stale leftovers the normal toggle-off can miss).

!!! warning "Don't remove SlaveTats overlays with RaceMenu"
    RaceMenu only clears the visible body overlay -- SlaveTats still has the tattoo in its own registry and will faithfully paint it back on the next game load. That is not Beeing Female re-applying it. Always remove tattoos via the Beeing Female MCM toggles (plus **Refresh Tattoos**) or the SlaveTats MCM, so the registry entry itself is removed.
