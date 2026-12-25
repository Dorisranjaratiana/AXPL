"
Check the values and save the record.
"
Class {
	#name : 'AXPLSaveCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLSaveCommand class >> defaultIconName [
	^ #smallSave
]

{ #category : 'accessing' }
AXPLSaveCommand class >> defaultShortcutKey [
	"Ctrl+Shift+S (Cmd+Shift+S on Mac): Ctrl+S alone is taken by Pharo's text fields
	(accept the input)."
	^ $s meta shift
]

{ #category : 'testing' }
AXPLSaveCommand >> canBeExecuted [
	^ self app notNil and: [ self app levelDropList selectedItem notNil ]
]

{ #category : 'executing' }
AXPLSaveCommand >> execute [
	self app save
]

{ #category : 'initialization' }
AXPLSaveCommand >> initialize [
	super initialize.
	self
		name: 'Enregistrer';
		description: 'Vérifier les valeurs et enregistrer le dossier.'
]
