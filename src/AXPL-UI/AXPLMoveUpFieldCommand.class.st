"
Ψ ⑬ : monter ce champ dune place dans le formulaire.
Grisée quand le champ est déjà en tête.
"
Class {
	#name : 'AXPLMoveUpFieldCommand',
	#superclass : 'AXPLFieldCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLMoveUpFieldCommand class >> menuOrder [
	^ 45
]

{ #category : 'testing' }
AXPLMoveUpFieldCommand >> canBeExecuted [
	^ self isPsiAvailable and: [ self app psiEngine canMove: self field label by: -1 ]
]

{ #category : 'executing' }
AXPLMoveUpFieldCommand >> execute [
	self app runPsiMove: self field label by: -1
]

{ #category : 'initialization' }
AXPLMoveUpFieldCommand >> initialize [
	super initialize.
	self
		name: 'Monter (Ψ)';
		description: 'Ψ ⑬ : monter ce champ dune place dans le formulaire.'
]
