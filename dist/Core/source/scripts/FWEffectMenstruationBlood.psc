Scriptname FWEffectMenstruationBlood Extends ActiveMagicEffect

; Runs on every BF fluid shader effect (VaginalBloodLow/High/Big, BreastMilk1-3)
; and washes it off when the actor swims.
;
; The blood effects (VaginalBloodLow/High, and the birth's VaginalBloodBig) also
; carry the "BF Menstruation" SlaveTats tattoo: it goes on when one starts and
; comes off when the last one ends, so every way the blood leaves (end of the
; period, swimming, a fresh pad or tampon, pregnancy, the end of recovery) takes
; the tattoo with it.
;
; Each effect's shader is painted for the CBBE body. On a UBE body it lands in
; the wrong place (the blood under the left breast, the milk on the waist), so
; there the shader is stopped and the UBE copy of the tattoo shows the blood.

Actor a
bool bFinished = false
; 1 = blood (Low/High/Big), 2 = another fluid. 0 = not known: an effect started
; before 3.6.13, or one that finished before OnEffectStart got this far.
int kind = 0
; set on a UBE body only: the shader to keep stopped. A load puts a persisting
; shader back, so OnUpdate stops it again.
EffectShader shader = none

Event OnEffectStart(Actor target, Actor caster)
	a = target
	RegisterForSingleUpdate(2.0)
	Form base = GetBaseObject()
	int shaderID = 0
	kind = 2
	if base
		if base == Game.GetFormFromFile(0x6EBA, "BeeingFemale.esm")
			kind = 1
			shaderID = 0x6EB8
		elseif base == Game.GetFormFromFile(0x6EBB, "BeeingFemale.esm")
			kind = 1
			shaderID = 0x6EB9
		elseif base == Game.GetFormFromFile(0xAF66, "BeeingFemale.esm")
			kind = 1
			shaderID = 0xAF63
		elseif base == Game.GetFormFromFile(0xD52A, "BeeingFemale.esm")
			shaderID = 0xA9FB
		elseif base == Game.GetFormFromFile(0x130D8, "BeeingFemale.esm")
			shaderID = 0x130D2
		elseif base == Game.GetFormFromFile(0x130D9, "BeeingFemale.esm")
			shaderID = 0x130D3
		endif
	endif
	FWController ctrl = Game.GetFormFromFile(0x182A, "BeeingFemale.esm") as FWController
	if !ctrl || bFinished
		return
	endif
	if shaderID && ctrl.IsUbeActor(target)
		EffectShader s = Game.GetFormFromFile(shaderID, "BeeingFemale.esm") as EffectShader
		if s && !bFinished
			shader = s
			s.Stop(target)
		endif
	endif
	if kind == 1 && !bFinished
		ctrl.ApplyMenstruationTattoo(target)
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
	if shader
		shader.Stop(a)
		if bFinished
			return
		endif
	endif
	RegisterForSingleUpdate(2.0)
EndEvent

Event OnEffectFinish(Actor target, Actor caster)
	bFinished = true
	; milk never carries the tattoo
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
