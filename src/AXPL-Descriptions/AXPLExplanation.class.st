"
② Explainability decorator attached to a SimpleRene description, without
subclassing it or hijacking one of its fields: it is stored in the
description's property dictionary (propertyAt: #axplExplanation), the
extension mechanism SimpleRene provides (SRTPropertyOwner).

It holds:
- texts: one explanation per level (Dictionary level → String);
- commonText: the common explanation, used for levels without their own text;
- origin: #declared (field declared in descriptionForAXPL) or #psi
  (field created at run time by the Ψ engine).

SimpleRene's #comment remains a help String, as its contract says (and as
Spec-Form displays it); it is the last fallback.

Usage:
	desc explanation: 'Same help at every level'.
	desc explanation: (Dictionary new at: #simple put: '...'; at: #expert put: '...'; yourself).
	desc explanation text: '...' forLevel: #base.
	desc commentFor: #base.
"
Class {
	#name : 'AXPLExplanation',
	#superclass : 'Object',
	#instVars : [
		'texts',
		'commonText',
		'origin'
	],
	#category : 'AXPL-Descriptions',
	#package : 'AXPL-Descriptions'
}

{ #category : 'instance creation' }
AXPLExplanation class >> common: aStringOrNil [
	^ self new commonText: aStringOrNil; yourself
]

{ #category : 'instance creation' }
AXPLExplanation class >> fromLegacyComment: anObject [
	"Takes over an old #comment: a String becomes the common explanation,
	a Dictionary (old AXPL v1 format) the explanations per level."

	(anObject isKindOf: Dictionary) ifTrue: [ ^ self perLevel: anObject ].
	(anObject isString and: [ anObject notEmpty ]) ifTrue: [ ^ self common: anObject ].
	^ self new
]

{ #category : 'instance creation' }
AXPLExplanation class >> perLevel: aDictionary [
	| explanation |
	explanation := self new.
	aDictionary keysAndValuesDo: [ :level :text | explanation text: text forLevel: level ].
	^ explanation
]

{ #category : 'modifying' }
AXPLExplanation >> beCommon: aStringOrNil [
	"The same explanation at every level: the per-level texts are forgotten."

	texts removeAll.
	self commonText: aStringOrNil
]

{ #category : 'accessing' }
AXPLExplanation >> commonText [
	^ commonText
]

{ #category : 'accessing' }
AXPLExplanation >> commonText: aStringOrNil [
	commonText := (aStringOrNil notNil and: [ aStringOrNil isEmpty ])
		ifTrue: [ nil ]
		ifFalse: [ aStringOrNil ]
]

{ #category : 'testing' }
AXPLExplanation >> hasTextFor: aLevel [
	^ (self textFor: aLevel) notNil
]

{ #category : 'initialization' }
AXPLExplanation >> initialize [
	super initialize.
	texts := Dictionary new.
	origin := #declared
]

{ #category : 'testing' }
AXPLExplanation >> isEmpty [
	^ texts isEmpty and: [ commonText isNil ]
]

{ #category : 'testing' }
AXPLExplanation >> isPsiCreated [
	^ origin = #psi
]

{ #category : 'accessing' }
AXPLExplanation >> levels [
	"The levels that have their own explanation."
	^ texts keys
]

{ #category : 'accessing' }
AXPLExplanation >> origin [
	^ origin
]

{ #category : 'accessing' }
AXPLExplanation >> origin: aSymbol [
	origin := aSymbol
]

{ #category : 'copying' }
AXPLExplanation >> postCopy [
	super postCopy.
	texts := texts copy
]

{ #category : 'printing' }
AXPLExplanation >> printOn: aStream [
	super printOn: aStream.
	aStream nextPut: $(.
	commonText ifNotNil: [ aStream print: commonText ].
	texts keysAndValuesDo: [ :level :text |
		aStream space; print: level; nextPutAll: ': '; print: text ].
	aStream nextPut: $)
]

{ #category : 'modifying' }
AXPLExplanation >> text: aString forLevel: aLevel [
	texts at: aLevel put: aString
]

{ #category : 'accessing' }
AXPLExplanation >> textFor: aLevel [
	"The level's own explanation, else the common explanation, else nil."
	^ texts at: aLevel ifAbsent: [ commonText ]
]
