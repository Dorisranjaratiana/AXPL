"
Check the values and save the record under a new name.
"
Class {
	#name : 'AXPLSaveAsCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLSaveAsCommand class >> defaultIconName [
	^ #smallSave
]

{ #category : 'testing' }
AXPLSaveAsCommand >> canBeExecuted [
	^ self app notNil and: [ self app levelDropList selectedItem notNil ]
]

{ #category : 'executing' }
AXPLSaveAsCommand >> execute [
	self app saveAs
]

{ #category : 'initialization' }
AXPLSaveAsCommand >> initialize [
	super initialize.
	self
		name: 'Enregistrer sous…';
		description: 'Vérifier les valeurs et enregistrer le dossier sous un nouveau nom.'
]
