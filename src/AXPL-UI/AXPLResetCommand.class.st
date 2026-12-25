"
Erase everything: new object, original form, neutral screen.
"
Class {
	#name : 'AXPLResetCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLResetCommand class >> defaultIconName [
	^ #smallCancel
]

{ #category : 'testing' }
AXPLResetCommand >> canBeExecuted [
	^ self app notNil
]

{ #category : 'executing' }
AXPLResetCommand >> execute [
	"Destructive action: only in the Dossier menu, with confirmation."
	self app runReset
]

{ #category : 'initialization' }
AXPLResetCommand >> initialize [
	super initialize.
	self
		name: 'Réinitialiser…';
		description: 'Tout effacer : nouvel objet, formulaire d''origine, écran neutre.'
]
