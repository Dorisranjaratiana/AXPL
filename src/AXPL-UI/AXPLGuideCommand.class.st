"
Open the AXΨL user guide (F1).
"
Class {
	#name : 'AXPLGuideCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLGuideCommand class >> defaultIconName [
	^ #help
]

{ #category : 'accessing' }
AXPLGuideCommand class >> defaultShortcutKey [
	"F1, the usual help key."
	^ KeyboardKey F1 asKeyCombination
]

{ #category : 'testing' }
AXPLGuideCommand >> canBeExecuted [
	^ self app notNil
]

{ #category : 'executing' }
AXPLGuideCommand >> execute [
	self app openGuide
]

{ #category : 'initialization' }
AXPLGuideCommand >> initialize [
	super initialize.
	self
		name: 'Guide d''utilisation';
		description: 'Les niveaux, les menus et les raccourcis d''AXΨL.'
]
