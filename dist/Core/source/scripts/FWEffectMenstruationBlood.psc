Scriptname FWEffectMenstruationBlood Extends ActiveMagicEffect  

; Runs on every BF fluid shader effect (VaginalBloodLow/High/Big, BreastMilk1-3)
; and washes it off when the actor swims.
;
; The two menstrual blood effects (VaginalBloodLow/High) also carry the
; "BF Menstruation" SlaveTats tattoo: it goes on when one starts and comes off
; when the last one ends, so every way the blood leaves (end of the period,
; swimming, a fresh pad or tampon, pregnancy) takes the tattoo with it.

Actor a
bool bFinished = false
; 1 = menstrual blood (Low/High), 2 = another fluid. 0 = not known: an effect
; started before 3.6.13, or one that finished before OnEffectStart got this far.
int kind = 0

Event OnEffectStart(Actor target, Actor caster)
	a = target
	RegisterForSingleUpdate(2.0)
	Form base = GetBaseObject()
	if base && (base == Game.GetFormFromFile(0x6EBA, "BeeingFemale.esm") || base == Game.GetFormFromFile(0x6EBB, "BeeingFemale.esm"))
		kind = 1
		FWController ctrl = Game.GetFormFromFile(0x182A, "BeeingFemale.esm") as FWController
		if ctrl
			ctrl.ApplyMenstruationTattoo(target)
		endif
	else
		kind = 2
	endif
EndEvent

Event OnUpdate()
	if bFinished
		return
	endif
	bool gone = !a || a.IsSwimming()
	; IsSwimming is an external call: the effect may have finished meanwhile
	if bFinished
		return
	endif
	if gone
		Dispel()
		return
	endif
	RegisterForSingleUpdate(2.0)
EndEvent

Event OnEffectFinish(Actor target, Actor caster)
	bFinished = true
	; milk and the big birth blood never carry the tattoo
	if !target || kind == 2 || Game.GetModByName("SlaveTats.esp") == 255
		return
	endif
	; Low and High replace each other (castMentrualBlood dispels one, then casts
	; the other) and a recast restarts the effect, so give the next one a moment
	; to land before deciding the blood is gone. A tattoo that is not applied
	; makes the remove a query only.
	Utility.Wait(1.0)
	FWController ctrl = Game.GetFormFromFile(0x182A, "BeeingFemale.esm") as FWController
	if ctrl
		ctrl.RemoveMenstruationTattooIfNoBlood(target)
	endif
EndEvent