"
Ψ ⑭ : masquer ce champ à tous les niveaux ; sa valeur est gardée. Refusé,
avec l'explication, pour un champ obligatoire.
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
