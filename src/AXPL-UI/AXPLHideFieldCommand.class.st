"
Ψ ⑭: hide this field at every level; its value is kept. Refused, with the
explanation, for a required field.
"
Class {
	#name : 'AXPLHideFieldCommand',
	#superclass : 'AXPLFieldCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLHideFieldCommand class >> menuOrder [
	^ 48
]

{ #category : 'testing' }
AXPLHideFieldCommand >> canBeExecuted [
	^ self isPsiAvailable
]

{ #category : 'executing' }
AXPLHideFieldCommand >> execute [
	self app runPsiHide: self field label
]

{ #category : 'initialization' }
AXPLHideFieldCommand >> initialize [
	super initialize.
	self
		name: 'Masquer (Ψ)';
		description: 'Ψ ⑭ : masquer ce champ, sans le supprimer.'
]
