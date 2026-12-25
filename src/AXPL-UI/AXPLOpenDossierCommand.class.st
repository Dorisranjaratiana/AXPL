"
Open a saved record (values and Ψ modifications).
"
Class {
	#name : 'AXPLOpenDossierCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLOpenDossierCommand class >> defaultIconName [
	^ #open
]

{ #category : 'accessing' }
AXPLOpenDossierCommand class >> defaultShortcutKey [
	"Ctrl+Shift+O (Cmd+Shift+O on Mac): Ctrl+O alone is already taken by Pharo
	(Ctrl+O then W opens the Playground…)."
	^ $o meta shift
]

{ #category : 'testing' }
AXPLOpenDossierCommand >> canBeExecuted [
	^ self app notNil
]

{ #category : 'executing' }
AXPLOpenDossierCommand >> execute [
	self app runOpenDossier
]

{ #category : 'initialization' }
AXPLOpenDossierCommand >> initialize [
	super initialize.
	self
		name: 'Ouvrir…';
		description: 'Ouvrir un dossier enregistré (valeurs et modifications Ψ).'
]
