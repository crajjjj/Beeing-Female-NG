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

Event OnEffectStart(Actor target, Actor caster)
	a = target
	RegisterForSingleUpdate(2.0)
	Form base = GetBaseObject()
	if base && (base == Game.GetFormFromFile(0x6EBA, "BeeingFemale.esm") || base == Game.GetFormFromFile(0x6EBB, "BeeingFemale.esm"))
		FWController ctrl = Game.GetFormFromFile(0x182A, "BeeingFemale.esm") as FWController
		if ctrl
			ctrl.ApplyMenstruationTattoo(target)
		endif
	endif
EndEvent

Event OnUpdate()
	if bFinished
		return
	endif
	If ! a || a.IsSwimming()
		Dispel()
		return
	EndIf
	RegisterForSingleUpdate(2.0)
EndEvent

Event OnEffectFinish(Actor target, Actor caster)
	bFinished = true
	if !target
		return
	endif
	; Checked on every effect of this script, not only Low/High: an effect that
	; started before this code existed never noted its own kind. Low and High
	; replace each other (castMentrualBlood dispels one, then casts the other)
	; and a recast restarts the effect, so give the next one a moment to land
	; before deciding the blood is gone. A tattoo that is not applied makes
	; the remove a query only.
	Utility.Wait(1.0)
	FWController ctrl = Game.GetFormFromFile(0x182A, "BeeingFemale.esm") as FWController
	if ctrl && !ctrl.HasMenstrualBlood(target)
		ctrl.RemoveMenstruationTattoo(target)
	endif
EndEvent