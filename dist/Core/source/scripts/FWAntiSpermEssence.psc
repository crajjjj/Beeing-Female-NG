Scriptname FWAntiSpermEssence extends activemagiceffect  

int property UpdateEvery = 10 auto
actor woman = none
float Strength = 0.0

FWController property Controller auto

Event OnEffectStart(Actor akTarget, Actor akCaster)
	; Check if the user is a woman
	woman=akTarget
	; the plugin fills a property named System, which this script does not have,
	; so Controller came up None and the wash-out never ran
	if !Controller
		Controller = Game.GetFormFromFile(0x182A, "BeeingFemale.esm") as FWController
	endif
	Utility.Wait(0.2)
	; the wash-out shader (_BFVaginalWater) is painted for the CBBE body and lands
	; on the flank of a UBE body: stop it there
	if Controller && Controller.IsUbeActor(woman)
		EffectShader water = Game.GetFormFromFile(0xBFA0, "BeeingFemale.esm") as EffectShader
		if water
			water.Stop(woman)
		endif
	endif
	Strength = GetMagnitude()
	Execute()
	if GetDuration()>=UpdateEvery
		RegisterForSingleUpdate(UpdateEvery)
	endif
endEvent

function Execute()
	Controller.WashOutSperm(woman, 2, Strength / 100)
endFunction

function OnUpdate()
	Execute()
	RegisterForSingleUpdate(UpdateEvery)
endfunction