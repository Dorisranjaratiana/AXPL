"
Context of the user's level (①): a field is shown if its level is lower than
or equal to the user's, according to the configured levels (AXPLFormBuilder
levels). This is AXΨL's original filtering, placed in the context hierarchy.
"
Class {
	#name : 'AXPLLevelContext',
	#superclass : 'AXPLContext',
	#instVars : [
		'builder'
	],
	#category : 'AXPL-Core',
	#package : 'AXPL-Core'
}

{ #category : 'instance creation' }
AXPLLevelContext class >> level: aLevel [
	"An unknown level is refused (AXPLFormBuilder >> userLevel:)."
	^ self new setLevel: aLevel
]

{ #category : 'testing' }
AXPLLevelContext >> accepts: aDescription [
	^ builder canUserSee: aDescription
]

{ #category : 'accessing' }
AXPLLevelContext >> explanationLevel [
	^ self level
]

{ #category : 'accessing' }
AXPLLevelContext >> label [
	^ 'Niveau ' , self level asString capitalized
]

{ #category : 'accessing' }
AXPLLevelContext >> level [
	^ builder userLevel
]

{ #category : 'explaining' }
AXPLLevelContext >> reasonForHiding: aDescription [
	aDescription isHiddenByPsi ifTrue: [ ^ 'masqué à la demande' ].
	^ 'visible à partir du niveau '
		, (AXPLFormBuilder requiredLevelFor: aDescription) asString capitalized
]

{ #category : 'initialization' }
AXPLLevelContext >> setLevel: aLevel [
	builder := AXPLFormBuilder new userLevel: aLevel; yourself
]
