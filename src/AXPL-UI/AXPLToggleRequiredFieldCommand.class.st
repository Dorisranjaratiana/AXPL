"
Ψ: make this field required, or optional if it already is: SimpleRene's
beRequired rule, read by validation and by the « Obligatoires seulement »
context. The name of the command follows the state of the description; it does
not exist for a check box, which always has a value.
"
Class {
	#name : 'AXPLToggleRequiredFieldCommand',
	#superclass : 'AXPLFieldCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'testing' }
AXPLToggleRequiredFieldCommand class >> appliesTo: aDescription [
	^ (aDescription isKindOf: SRBooleanDescription) not
]

{ #category : 'accessing' }
AXPLToggleRequiredFieldCommand class >> menuOrder [
	^ 35
]

{ #category : 'testing' }
AXPLToggleRequiredFieldCommand >> canBeExecuted [
	^ self isPsiAvailable
]

{ #category : 'executing' }
AXPLToggleRequiredFieldCommand >> execute [
	self app runPsiToggleRequired: self field label
]

{ #category : 'initialization' }
AXPLToggleRequiredFieldCommand >> initialize [
	super initialize.
	self
		name: 'Rendre obligatoire (Ψ)';
		description: 'Ψ : rendre ce champ obligatoire ou facultatif (annulable).'
]

{ #category : 'initialization' }
AXPLToggleRequiredFieldCommand >> setField: aDescription [
	super setField: aDescription.
	self name: (aDescription isRequired
		ifTrue: [ 'Rendre facultatif (Ψ)' ]
		ifFalse: [ 'Rendre obligatoire (Ψ)' ])
]
