"
Ψ: add a field to the form while the application is running.
"
Class {
	#name : 'AXPLPsiCreateFieldCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLPsiCreateFieldCommand class >> defaultIconName [
	^ #add
]

{ #category : 'accessing' }
AXPLPsiCreateFieldCommand class >> defaultShortcutKey [
	"Ctrl+Shift+N (Cmd+Shift+N on Mac)"
	^ $n meta shift
]

{ #category : 'testing' }
AXPLPsiCreateFieldCommand >> canBeExecuted [
	^ self isPsiAvailable
]

{ #category : 'executing' }
AXPLPsiCreateFieldCommand >> execute [
	self app runPsiCreateField
]

{ #category : 'initialization' }
AXPLPsiCreateFieldCommand >> initialize [
	super initialize.
	self
		name: 'Nouveau champ…';
		description: 'Ψ : ajouter un champ au formulaire pendant l''exécution.'
]

{ #category : 'testing' }
AXPLPsiCreateFieldCommand class >> isPsi [
	^ true
]
