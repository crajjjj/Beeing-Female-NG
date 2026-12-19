Scriptname BF_Test Hidden
{Console test harness, run through ConsoleUtil Extended (SKSE\CustomConsole\BF_Test.yaml):
   bftest status       her cycle phase, menstrual blood, pad or tampon, cramps, settings, tattoo
   bftest start [1]    put the menstrual blood on her now (0 light, the default; 1 heavy)
   bftest stop         take the menstrual blood off her now
   bftest phase 3      move her cycle to a phase (0 follicular, 1 ovulation, 2 luteal, 3 menstruation)
   bftest impregnate [n]  make her pregnant now (n babies; 0, the default, lets BF roll it)
   bftest trimester 2  move her pregnancy to trimester 1, 2 or 3
   bftest birth        she gives birth now (once the console is closed)
 Target: the actor clicked in the console, else the one under the crosshair, else the player.}

; Nothing printed here may contain a percent sign: ConsoleUtil Extended prints
; through a printf-style call, where a stray one crashes the game.

; params in YAML order: none
Function Status() Global
	Actor a = Target()
	FWSystem sys = System()
	FWController ctrl = Controller()
	if !sys || !ctrl
		Print("bftest: BeeingFemale.esm is not loaded")
		return
	endif
	Actor player = Game.GetPlayer()
	String who = "NPC"
	if a == player
		who = "player"
	endif
	String sex = "female"
	if a.GetLeveledActorBase().GetSex() == 0
		sex = "male"
	endif
	Print("bftest status: " + NameOf(a) + " (" + who + ", " + sex + ")")

	int valid = sys.IsValidateFemaleActor(a)
	bool tracked = a == player || StorageUtil.FormListFind(none, "FW.SavedNPCs", a) >= 0
	if valid <= 0
		Print("  cycle: BF does not cycle her (validation code " + valid + ")")
	elseif !tracked
		Print("  cycle: not tracked yet (BF picks her up on its next scan, or bftest phase adds her)")
	else
		int st = StorageUtil.GetIntValue(a, "FW.CurrentState", 0)
		float day = Utility.GetCurrentGameTime() - StorageUtil.GetFloatValue(a, "FW.StateEnterTime")
		float span = sys.getStateDuration(st, a)
		Print("  cycle: " + StateName(st) + " (phase " + st + "), day " + Fmt2(day) + " of " + Fmt2(span))
	endif

	String blood = "none"
	if a.HasMagicEffect(Game.GetFormFromFile(0xAF66, "BeeingFemale.esm") as MagicEffect)
		blood = "birth"
	elseif a.HasMagicEffect(Game.GetFormFromFile(0x6EBB, "BeeingFemale.esm") as MagicEffect)
		blood = "heavy"
	elseif a.HasMagicEffect(Game.GetFormFromFile(0x6EBA, "BeeingFemale.esm") as MagicEffect)
		blood = "light"
	endif
	String cramps = "no"
	if a.HasSpell(Game.GetFormFromFile(0x53C8, "BeeingFemale.esm"))
		cramps = "yes"
	endif
	Print("  menstrual blood: " + blood + "; cramps: " + cramps + "; worn: " + HygieneWorn(a))

	GlobalVariable menstruating = Game.GetFormFromFile(0x648BC, "BeeingFemale.esm") as GlobalVariable
	Print("  MCM: menstrual blood " + OnOff(menstruating && menstruating.GetValueInt() == 1) + ", menstruation tattoos " + OnOff(sys.cfg.MenstruationTattoos))

	String body = "not UBE"
	if ctrl.IsUbeActor(a)
		body = "UBE (the blood shader is painted for CBBE, so BF stops it on her and the tattoo shows the blood)"
	endif
	if Game.GetModByName("SlaveTats.esp") == 255
		Print("  tattoo: SlaveTats is not installed; body " + body)
	else
		String texture = AppliedMenstruationTexture(a)
		if texture == ""
			Print("  tattoo: off; body " + body)
		else
			Print("  tattoo: on, texture " + texture + "; body " + body)
		endif
	endif
EndFunction

; Casts the blood the way her cycle does (castMentrualBlood): the other
; strength is dispelled first, so this also tests the light/heavy swap. Her
; cycle is not touched, and the MCM "Menstrual blood" toggle is not asked for the
; cast: this tests the effect itself. The tattoo still follows that toggle.
; params in YAML order: level
Function Start(int level) Global
	Actor a = Target()
	Spell low = Game.GetFormFromFile(0x6EBC, "BeeingFemale.esm") as Spell
	Spell high = Game.GetFormFromFile(0x6EBD, "BeeingFemale.esm") as Spell
	FWController ctrl = Controller()
	if !low || !high || !ctrl
		Print("bftest: BeeingFemale.esm is not loaded")
		return
	endif
	if !a.Is3DLoaded()
		Print("bftest start: " + NameOf(a) + " is not loaded, nothing cast")
		return
	endif
	String strength = "light"
	if level > 0
		strength = "heavy"
		a.DispelSpell(low)
		high.Cast(a, a)
	else
		a.DispelSpell(high)
		low.Cast(a, a)
	endif
	Print("bftest start: " + strength + " menstrual blood cast on " + NameOf(a))
	bool ube = ctrl.IsUbeActor(a)
	if ube
		Print("  UBE body: the blood shader is painted for CBBE, so BF stops it on her and the tattoo shows the blood")
	endif

	GlobalVariable menstruating = Game.GetFormFromFile(0x648BC, "BeeingFemale.esm") as GlobalVariable
	bool bloodOn = menstruating && menstruating.GetValueInt() == 1
	if !bloodOn
		Print("  MCM 'Menstrual blood' is off: her cycle will not cast it again, and no tattoo")
	endif
	if Game.GetModByName("SlaveTats.esp") == 255
		Print("  SlaveTats is not installed: no tattoo")
	elseif ctrl.MenstruationTattooWanted(a)
		Print("  the tattoo goes on with the blood; bftest status shows it")
	elseif bloodOn && ube
		Print("  no tattoo: the UBE tattoo textures are not installed (reinstall BF and tick UBE tattoo copies)")
	elseif bloodOn
		Print("  MCM 'Menstruation tattoos' is off: no tattoo")
	endif
EndFunction

; Dispels both strengths, as the end of her period does. The tattoo is removed
; by the effect's own OnEffectFinish, which waits one second of real time first,
; and that wait does not run while the console is open.
; params in YAML order: none
Function Stop() Global
	Actor a = Target()
	Spell low = Game.GetFormFromFile(0x6EBC, "BeeingFemale.esm") as Spell
	Spell high = Game.GetFormFromFile(0x6EBD, "BeeingFemale.esm") as Spell
	FWController ctrl = Controller()
	if !low || !high || !ctrl
		Print("bftest: BeeingFemale.esm is not loaded")
		return
	endif
	bool had = ctrl.HasMenstrualBlood(a)
	a.DispelSpell(low)
	a.DispelSpell(high)
	if had
		Print("bftest stop: menstrual blood dispelled on " + NameOf(a) + "; the tattoo comes off about a second after the console closes")
	else
		Print("bftest stop: " + NameOf(a) + " had no menstrual blood; dispelled anyway")
	endif
EndFunction

; Moves her menstrual cycle through FWController.ChangeState, the call the
; MCM cheat page makes, so the phase's own enter and exit run: entering 3 adds
; the cramps and her pad, leaving 3 takes the blood off. The blood itself comes
; from her cycle's later ticks, at random; bftest start shows it at once.
; Pregnancy is left alone: a pregnant woman is refused.
; params in YAML order: phase
Function Phase(int newPhase) Global
	Actor a = Target()
	FWSystem sys = System()
	FWController ctrl = Controller()
	if !sys || !ctrl
		Print("bftest: BeeingFemale.esm is not loaded")
		return
	endif
	if newPhase < 0 || newPhase > 3
		Print("bftest phase: takes 0-3 (0 follicular, 1 ovulation, 2 luteal, 3 menstruation)")
		return
	endif
	int valid = sys.IsValidateFemaleActor(a)
	if valid <= 0
		Print("bftest phase: BF does not cycle " + NameOf(a) + " (validation code " + valid + ")")
		return
	endif
	int old = StorageUtil.GetIntValue(a, "FW.CurrentState", 0)
	if old > 3
		Print("bftest phase: " + NameOf(a) + " is in " + StateName(old) + "; this moves the menstrual cycle only")
		return
	endif
	ctrl.ChangeState(a, newPhase)
	Print("bftest phase: " + NameOf(a) + " " + StateName(old) + " -> " + StateName(StorageUtil.GetIntValue(a, "FW.CurrentState", 0)))
EndFunction

; Makes her pregnant now, with the fathers the MCM cheat page's "Job to do"
; picks: the men whose sperm is in her, else one of BF's stock cheat fathers
; (which never resolve: the baby has no father). With a MAN selected in the
; console, the player is the mother and he is the father. Goes through ImpregnateA, so the conception event and the add-ons run as for
; a real conception; fertility, contraception and the lore-friendly check are
; skipped. 0 children lets BF roll the number, as a conception does.
; params in YAML order: children
Function Impregnate(int children) Global
	Actor a = Target()
	FWSystem sys = System()
	FWController ctrl = Controller()
	if !sys || !ctrl
		Print("bftest: BeeingFemale.esm is not loaded")
		return
	endif
	; A man selected in the console fathers the PLAYER's pregnancy. The stock fathers
	; are NPC base records (CheatAddFather), which never resolve to an Actor, so without
	; this no test pregnancy had a father of any race.
	Actor chosenFather = None
	Actor player = Game.GetPlayer()
	if a != player && sys.IsValidateFemaleActor(a) <= 0 && sys.IsValidateMaleActor(a, true) > 0
		chosenFather = a
		a = player
	endif
	int valid = sys.IsValidateFemaleActor(a)
	if valid <= 0
		Print("bftest impregnate: BF does not cycle " + NameOf(a) + " (validation code " + valid + ")")
		return
	endif
	int old = StorageUtil.GetIntValue(a, "FW.CurrentState", 0)
	if old >= 4 && old <= 7
		Print("bftest impregnate: " + NameOf(a) + " is already pregnant (" + StateName(old) + "); use bftest trimester or bftest birth")
		return
	endif
	Actor[] fathers
	if chosenFather
		fathers = new Actor[1]
		fathers[0] = chosenFather
	else
		fathers = ctrl.GetRelevantSpermActors(a, true)
	endif
	if !fathers || fathers.Length == 0
		fathers = new Actor[1]
		int n = sys.CheatAddFather.Length
		if n > 0
			fathers[0] = Game.GetForm(sys.CheatAddFather[Utility.RandomInt(0, n - 1)]) as Actor
		endif
	endif
	if children <= 0
		children = sys.calculateNumChildren(a)
	endif
	ctrl.ImpregnateA(a, fathers, children)
	int now = StorageUtil.GetIntValue(a, "FW.CurrentState", 0)
	if now != 4
		if a != Game.GetPlayer() && !sys.cfg.NPCCanBecomePregnant
			Print("bftest impregnate: refused, the MCM option for NPC pregnancies is off")
		elseif sys.IsParasitePregnant(a)
			Print("bftest impregnate: refused, " + NameOf(a) + " carries a parasite pregnancy")
		else
			Print("bftest impregnate: refused, " + NameOf(a) + " is in " + StateName(now))
		endif
		return
	endif
	SetBellyOf(a)
	int babies = StorageUtil.GetIntValue(a, "FW.NumChilds", 0)
	String who = ""
	int i = 0
	while i < babies
		Actor f = StorageUtil.FormListGet(a, "FW.ChildFather", i) as Actor
		String name = "unknown"
		if f
			name = NameOf(f)
		endif
		if i > 0
			who = who + ", "
		endif
		who = who + name
		i += 1
	endwhile
	Print("bftest impregnate: " + NameOf(a) + " is pregnant (Trimester 1) with " + babies + "; father of each: " + who)
EndFunction

; Moves a pregnant woman to trimester 1, 2 or 3 through ChangeState, the call
; the MCM cheat page makes, and redraws her belly for it.
; params in YAML order: trimester
Function Trimester(int trimester) Global
	Actor a = Target()
	FWController ctrl = Controller()
	if !ctrl
		Print("bftest: BeeingFemale.esm is not loaded")
		return
	endif
	if trimester < 1 || trimester > 3
		Print("bftest trimester: takes 1-3")
		return
	endif
	int old = StorageUtil.GetIntValue(a, "FW.CurrentState", 0)
	if old < 4 || old > 6
		Print("bftest trimester: " + NameOf(a) + " is in " + StateName(old) + "; this moves a pregnancy before labor only (bftest impregnate first)")
		return
	endif
	ctrl.ChangeState(a, 3 + trimester)
	int now = StorageUtil.GetIntValue(a, "FW.CurrentState", 0)
	if now != 3 + trimester
		Print("bftest trimester: refused, " + NameOf(a) + " stays in " + StateName(now) + " (a miscarriage under way, or NPC pregnancies off in the MCM)")
		return
	endif
	SetBellyOf(a)
	Print("bftest trimester: " + NameOf(a) + " " + StateName(old) + " -> " + StateName(now))
EndFunction

; Gives birth now, the way the MCM cheat page's "Job to do" does: labor, then
; GiveBirth. The birth plays once the console is closed, and a SexLab or OStim
; scene she is in still holds it back (up to about 15 minutes).
; params in YAML order: none
Function Birth() Global
	Actor a = Target()
	FWController ctrl = Controller()
	if !ctrl
		Print("bftest: BeeingFemale.esm is not loaded")
		return
	endif
	int old = StorageUtil.GetIntValue(a, "FW.CurrentState", 0)
	if old < 4 || old > 7
		Print("bftest birth: " + NameOf(a) + " is not pregnant (" + StateName(old) + "); bftest impregnate first")
		return
	endif
	int babies = StorageUtil.GetIntValue(a, "FW.NumChilds", 0)
	if babies <= 0
		Print("bftest birth: " + NameOf(a) + " is in " + StateName(old) + " but carries no baby (a miscarriage)")
		return
	endif
	if old != 7
		ctrl.ChangeState(a, 7)
		if StorageUtil.GetIntValue(a, "FW.CurrentState", 0) != 7
			Print("bftest birth: refused, " + NameOf(a) + " could not go into labor (a miscarriage under way, or NPC pregnancies off in the MCM)")
			return
		endif
	endif
	SetBellyOf(a)
	Print("bftest birth: " + NameOf(a) + " gives birth to " + babies + " once you close the console")
	ctrl.GiveBirth(a)
EndFunction

; ---------------------------------------------------------------------------

Actor Function Target() Global
	Actor a = ConsoleUtil.GetSelectedReference() as Actor
	if !a
		a = Game.GetCurrentCrosshairRef() as Actor
	endif
	if !a
		a = Game.GetPlayer()
	endif
	return a
EndFunction

FWSystem Function System() Global
	return Game.GetFormFromFile(0xD62, "BeeingFemale.esm") as FWSystem
EndFunction

FWController Function Controller() Global
	return Game.GetFormFromFile(0x182A, "BeeingFemale.esm") as FWController
EndFunction

; the belly after a state change, as the MCM cheat page redraws it
Function SetBellyOf(Actor a) Global
	if a == Game.GetPlayer()
		FWSystem sys = System()
		if sys && sys.Player
			sys.Player.SetBelly()
		endif
	else
		FWController ctrl = Controller()
		if ctrl
			ctrl.SetBelly(a)
		endif
	endif
EndFunction

Function Print(String msg) Global
	MiscUtil.PrintConsole(msg)
EndFunction

String Function NameOf(Actor a) Global
	return FWUtility.StringReplace(a.GetDisplayName(), "%", "pct")
EndFunction

String Function OnOff(bool b) Global
	if b
		return "on"
	endif
	return "off"
EndFunction

String Function StateName(int st) Global
	if st == 0
		return "Follicular"
	elseif st == 1
		return "Ovulation"
	elseif st == 2
		return "Luteal"
	elseif st == 3
		return "Menstruation"
	elseif st == 4
		return "Trimester 1"
	elseif st == 5
		return "Trimester 2"
	elseif st == 6
		return "Trimester 3"
	elseif st == 7
		return "Labor pains"
	elseif st == 8
		return "Recovery"
	endif
	return "state " + st
EndFunction

; two decimals without the float's six
String Function Fmt2(float f) Global
	String sign = ""
	if f < 0.0
		sign = "-"
		f = 0.0 - f
	endif
	int hundredths = Math.Floor(f * 100.0 + 0.5)
	int whole = hundredths / 100
	int frac = hundredths - whole * 100
	if frac < 10
		return sign + whole + ".0" + frac
	endif
	return sign + whole + "." + frac
EndFunction

String Function HygieneWorn(Actor a) Global
	if a.IsEquipped(Game.GetFormFromFile(0xAF61, "BeeingFemale.esm"))
		return "pad"
	elseif a.IsEquipped(Game.GetFormFromFile(0xAF62, "BeeingFemale.esm"))
		return "bloody pad"
	elseif a.IsEquipped(Game.GetFormFromFile(0x64358, "BeeingFemale.esm"))
		return "tampon"
	elseif a.IsEquipped(Game.GetFormFromFile(0x63DF5, "BeeingFemale.esm"))
		return "bloody tampon"
	endif
	return "no pad or tampon"
EndFunction

; The texture of her applied "BF Menstruation" tattoo, "" when it is not on.
; Only called with SlaveTats installed, which brings JContainers.
String Function AppliedMenstruationTexture(Actor a) Global
	int template = JValue.retain(JMap.object(), "BF_Test")
	int matches = JValue.retain(JArray.object(), "BF_Test")
	JMap.setStr(template, "section", "BF Menstruation")
	JMap.setStr(template, "name", "Menstrual blood")
	String texture = ""
	if !SlaveTats.query_applied_tattoos(a, template, matches) && JArray.count(matches) > 0
		texture = JMap.getStr(JArray.getObj(matches, 0), "texture")
		if texture == ""
			texture = "(none recorded)"
		endif
	endif
	JValue.release(template)
	JValue.release(matches)
	return texture
EndFunction
