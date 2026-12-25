"
Ψ ⑬ : descendre ce champ dune place dans le formulaire.
Grisée quand le champ est déjà en dernier.
"
Class {
	#name : 'AXPLMoveDownFieldCommand',
	#superclass : 'AXPLFieldCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLMoveDownFieldCommand class >> menuOrder [
	^ 46
]

{ #category : 'testing' }
AXPLMoveDownFieldCommand >> canBeExecuted [
	^ self isPsiAvailable and: [ self app psiEngine canMove: self field label by: 1 ]
]

{ #category : 'executing' }
AXPLMoveDownFieldCommand >> execute [
	self app runPsiMove: self field label by: 1
]

{ #category : 'initialization' }
AXPLMoveDownFieldCommand >> initialize [
	super initialize.
	self
		name: 'Descendre (Ψ)';
		description: 'Ψ ⑬ : descendre ce champ dune place dans le formulaire.'
]
