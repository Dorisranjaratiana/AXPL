"
② « Pourquoi ce champ ? » (why this field?): what the meta-model says about the
field (type, required or not, required level, origin (declared or created by Ψ)
and explanation at the displayed level), a warning if that text is older than a
change of the field, then its history: the Ψ modifications
still in force, as sentences recalculated from the trace (renamed from X to Y
on …, moved from level Simple to level Expert on …).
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
	"In an input field: Ctrl+Shift+P (Cmd+Shift+P on Mac), ""why?""."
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
	| level explanation history unreviewed |
	level := self app currentContext
		ifNil: [ AXPLFormBuilder requiredLevelFor: self field ]
		ifNotNil: [ :context | context explanationLevel ifNil: [ AXPLFormBuilder requiredLevelFor: self field ] ].
	explanation := self field commentFor: level.
	history := self app psiEngine historySentencesOf: self field.
	^ String streamContents: [ :stream |
		stream
			nextPutAll: self field label;
			nextPutAll: ' - ';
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
		"At the Ψ level, every level whose text is older than a change; elsewhere,
		only the text being read."
		unreviewed := self app isPsiAvailable
			ifTrue: [ self app psiEngine unreviewedLevelsOf: self field ]
			ifFalse: [
				(self app psiEngine unreviewedChangesOf: self field forLevel: level)
					ifEmpty: [ #() ]
					ifNotEmpty: [ { level } ] ].
		unreviewed isEmpty ifFalse: [
			stream cr; nextPutAll: (self app unreviewedWarningFor: self field levels: unreviewed) ].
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
