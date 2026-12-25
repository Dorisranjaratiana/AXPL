"
Greyed entry of the Champs menu as long as no level is chosen: it explains why
the menu is empty (and avoids a menu without entries, which Pharo cannot open).
"
Class {
	#name : 'AXPLNoFieldCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'testing' }
AXPLNoFieldCommand >> canBeExecuted [
	^ false
]

{ #category : 'executing' }
AXPLNoFieldCommand >> execute [
	"Never executed: the entry is always greyed out."
]

{ #category : 'initialization' }
AXPLNoFieldCommand >> initialize [
	super initialize.
	self
		name: 'Aucun champ - choisissez d''abord un niveau';
		description: 'Choisissez un niveau dans la liste en haut à droite pour afficher les champs.'
]
