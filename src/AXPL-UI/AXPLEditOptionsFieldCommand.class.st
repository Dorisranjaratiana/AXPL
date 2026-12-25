"
Ψ: change the options of a choice field. This command only exists for a choice
description (SimpleRene's SROptionDescription).
"
Class {
	#name : 'AXPLEditOptionsFieldCommand',
	#superclass : 'AXPLFieldCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'testing' }
AXPLEditOptionsFieldCommand class >> appliesTo: aDescription [
	^ aDescription isKindOf: SROptionDescription
]

{ #category : 'accessing' }
AXPLEditOptionsFieldCommand class >> menuOrder [
	^ 38
]

{ #category : 'testing' }
AXPLEditOptionsFieldCommand >> canBeExecuted [
	^ self isPsiAvailable
]

{ #category : 'executing' }
AXPLEditOptionsFieldCommand >> execute [
	self app runPsiEditOptions: self field label
]

{ #category : 'initialization' }
AXPLEditOptionsFieldCommand >> initialize [
	super initialize.
	self
		name: 'Modifier les options… (Ψ)';
		description: 'Ψ : changer la liste des choix de ce champ (annulable).'
]
