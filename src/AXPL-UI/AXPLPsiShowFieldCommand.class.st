"
Ψ ⑭ : choisir un champ masqué et le réafficher. Grisée s'il n'y en a aucun.
"
Class {
	#name : 'AXPLPsiShowFieldCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'testing' }
AXPLPsiShowFieldCommand >> canBeExecuted [
	^ self isPsiAvailable and: [ self app psiEngine hiddenLabels notEmpty ]
]

{ #category : 'executing' }
AXPLPsiShowFieldCommand >> execute [
	self app runPsiShow
]

{ #category : 'initialization' }
AXPLPsiShowFieldCommand >> initialize [
	super initialize.
	self
		name: 'Afficher un champ masqué…';
		description: 'Ψ ⑭ : réafficher un champ masqué.'
]

{ #category : 'testing' }
AXPLPsiShowFieldCommand class >> isPsi [
	^ true
]
