"
Command generated from a description: commandsFor: creates, for a field, one
instance of each concrete subclass that applies to this description
(appliesTo:). The commands therefore depend on the description: « Modifier les
options… » only exists for a choice field, « Rendre obligatoire / facultatif »
follows the state of the field and does not exist for a check box. Adding a
command = adding a subclass; the menus, the right clicks and the shortcuts show
it at once.
"
Class {
	#name : 'AXPLFieldCommand',
	#superclass : 'AXPLCommand',
	#instVars : [
		'field'
	],
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'instance creation' }
AXPLFieldCommand class >> commandsFor: aDescription [
	"One command of each kind for this field, in menu order."
	^ ((self allSubclasses select: [ :each | each isAbstract not and: [ each appliesTo: aDescription ] ])
		asSortedCollection: [ :a :b | a menuOrder <= b menuOrder ])
			asArray collect: [ :each | each on: aDescription ]
]

{ #category : 'testing' }
AXPLFieldCommand class >> appliesTo: aDescription [
	"Does this kind of command make sense for this field? By default, yes:
	subclasses restrict it according to the description."
	^ true
]

{ #category : 'testing' }
AXPLFieldCommand class >> isAbstract [
	^ self == AXPLFieldCommand
]

{ #category : 'accessing' }
AXPLFieldCommand class >> menuOrder [
	^ 100
]

{ #category : 'instance creation' }
AXPLFieldCommand class >> on: aDescription [
	^ self new setField: aDescription
]

{ #category : 'accessing' }
AXPLFieldCommand >> field [
	"The SimpleRene description of the targeted field."
	^ field
]

{ #category : 'initialization' }
AXPLFieldCommand >> setField: aDescription [
	field := aDescription
]

{ #category : 'testing' }
AXPLFieldCommand class >> isPsi [
	"The commands of a field modify its description through Ψ, except « Pourquoi ce
	champ ? » (AXPLExplainFieldCommand)."
	^ true
]
