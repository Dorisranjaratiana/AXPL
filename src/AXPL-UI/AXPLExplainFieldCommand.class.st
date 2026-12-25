"
② « Pourquoi ce champ ? » : ce que le méta-modèle dit du champ — type,
obligatoire ou non, niveau requis, origine (déclaré ou créé par Ψ) et
explication au niveau affiché —, puis son histoire : les modifications Ψ
encore actives, en phrases recalculées depuis la trace (renommé de X en
Y le …, passé du niveau Simple au niveau Expert le …).
"
Class {
	#name : 'AXPLExplainFieldCommand',
	#superclass : 'AXPLFieldCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLExplainFieldCommand class >> defaultIconName [
	^ #help
]

{ #category : 'accessing' }
AXPLExplainFieldCommand class >> menuOrder [
	^ 10
]

{ #category : 'accessing' }
AXPLExplainFieldCommand class >> defaultShortcutKey [
	"Dans un champ de saisie : Ctrl+Maj+P (Cmd+Maj+P sur Mac), « pourquoi ? »."
	^ $p meta shift
]

{ #category : 'testing' }
AXPLExplainFieldCommand >> canBeExecuted [
	^ self app notNil
]

{ #category : 'executing' }
AXPLExplainFieldCommand >> execute [
	self app tell: self explanationText title: 'Pourquoi ce champ ?'
]

{ #category : 'accessing' }
AXPLExplainFieldCommand >> explanationText [
	| level explanation history |
	level := self app currentContext
		ifNil: [ AXPLFormBuilder requiredLevelFor: self field ]
		ifNotNil: [ :context | context explanationLevel ifNil: [ AXPLFormBuilder requiredLevelFor: self field ] ].
	explanation := self field commentFor: level.
	history := self app psiEngine historySentencesOf: self field.
	^ String streamContents: [ :stream |
		stream
			nextPutAll: self field label;
			nextPutAll: ' — ';
			nextPutAll: (self field isRequired ifTrue: [ 'champ obligatoire' ] ifFalse: [ 'champ facultatif' ]);
			nextPutAll: ' (';
			nextPutAll: self field class name;
			nextPutAll: ')';
			cr;
			nextPutAll: 'Visible à partir du niveau ';
			nextPutAll: (AXPLFormBuilder requiredLevelFor: self field) asString capitalized;
			cr;
			nextPutAll: ((self field axplExplanation notNil and: [ self field axplExplanation isPsiCreated ])
				ifTrue: [ 'Champ créé par Ψ pendant l''exécution' ]
				ifFalse: [ 'Champ déclaré dans descriptionForAXPL' ]).
		explanation isEmpty ifFalse: [
			stream
				cr;
				nextPutAll: 'Explication (';
				nextPutAll: level asString capitalized;
				nextPutAll: ') : ';
				nextPutAll: explanation ].
		history isEmpty ifFalse: [
			stream cr; nextPutAll: 'Histoire du champ :'.
			history do: [ :sentence |
				stream cr; nextPutAll: '- '; nextPutAll: sentence capitalized ] ] ]
]

{ #category : 'initialization' }
AXPLExplainFieldCommand >> initialize [
	super initialize.
	self
		name: 'Pourquoi ce champ ?';
		description: '② Ce que le méta-modèle dit de ce champ, et son explication.'
]

{ #category : 'testing' }
AXPLExplainFieldCommand class >> isPsi [
	^ false
]
