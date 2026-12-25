"
""Adaptive filtering engine. Implements relation ① (A → Meta).
Receives: targetObject, userLevel, metaContainer.
build: returns only the descriptions visible at the level.
canUserSee:: filtering by rank; a level sees the fields of its own rank and
of all lower ranks; the most privileged level sees everything.
Never recreates the container: always works on the shared metaContainer.

Levels can be configured without modifying the framework:
    AXPLFormBuilder levels: #(#visiteur #simple #base #expert).
    AXPLFormBuilder resetLevels.    ""back to #(#simple #base #expert)""
""
"
Class {
	#name : 'AXPLFormBuilder',
	#superclass : 'Object',
	#instVars : [
		'userLevel',
		'targetObject',
		'metaContainer'
	],
	#classInstVars : [
		'levels'
	],
	#category : 'AXPL-Core',
	#package : 'AXPL-Core'
}

{ #category : 'accessing' }
AXPLFormBuilder class >> defaultLevels [
	^ #( #simple #base #expert )
]

{ #category : 'accessing' }
AXPLFormBuilder class >> levels [
	"Single source of the levels known to the whole framework (filtering ①,
	Ψ validation, lists of the UI), from least to most privileged."
	^ levels ifNil: [ self defaultLevels ]
]

{ #category : 'accessing' }
AXPLFormBuilder class >> levels: anArrayOfSymbols [
	anArrayOfSymbols isEmpty ifTrue: [
		Error signal: 'Il faut au moins un niveau.' ].
	anArrayOfSymbols asSet size = anArrayOfSymbols size ifFalse: [
		Error signal: 'Niveaux en double : ' , anArrayOfSymbols printString ].
	levels := anArrayOfSymbols asArray
]

{ #category : 'accessing' }
AXPLFormBuilder class >> mostPrivilegedLevel [
	"The level that sees everything; it is also the one with access to Ψ in the UI."
	^ self levels last
]

{ #category : 'querying' }
AXPLFormBuilder class >> requiredLevelFor: aDescription [
	"② The lowest level that unlocks this field: the answer to ""why is this
	field hidden?"". A field with an unknown level is seen only by the most
	privileged level (see canUserSee:)."
	^ (self levels includes: aDescription level)
		ifTrue: [ aDescription level ]
		ifFalse: [ self mostPrivilegedLevel ]
]

{ #category : 'accessing' }
AXPLFormBuilder class >> resetLevels [
	levels := nil
]

{ #category : 'building' }
AXPLFormBuilder >> build [
    metaContainer ifNil: [
        Error signal: targetObject class name ,
            ' : metaContainer non initialisé.' ].
    ^ metaContainer children select: [ :d | self canUserSee: d ]
]

{ #category : 'testing' }
AXPLFormBuilder >> canUserSee: aDescription [
    "Visible if the field's rank is lower than or equal to the user's. A field
    whose level is unknown (a typo in descriptionForAXPL) is seen only by
    the most privileged level, as before; never exposed to others by
    mistake."
    "⑭ A field hidden by Ψ is seen at no level."
    | levels userRank fieldRank |
    aDescription isHiddenByPsi ifTrue: [ ^ false ].
    levels := self class levels.
    userRank := levels indexOf: userLevel.
    userRank = levels size ifTrue: [ ^ true ].
    fieldRank := levels indexOf: aDescription level.
    ^ fieldRank > 0 and: [ fieldRank <= userRank ]
]

{ #category : 'accessing' }
AXPLFormBuilder >> metaContainer: aContainer [
    metaContainer := aContainer
]

{ #category : 'accessing' }
AXPLFormBuilder >> targetObject: anObject [
	"The business object to describe (any class implementing descriptionForAXPL)"
	targetObject := anObject
]

{ #category : 'accessing' }
AXPLFormBuilder >> userLevel [
	^ userLevel
]

{ #category : 'accessing' }
AXPLFormBuilder >> userLevel: aSymbol [
	"An invalid level used to be silently treated as the lowest one, which is
	dangerous as soon as the level comes from outside (file, input, another
	program)."
	(self class levels includes: aSymbol) ifFalse: [
		Error signal: 'Niveau invalide : ' , aSymbol printString ,
			' (attendu l''un de ' , self class levels printString , ')' ].
	userLevel := aSymbol
]
