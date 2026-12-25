"
Context that removes optional descriptions: only required fields (beRequired)
are shown. Combined with a level, it gives a minimal form, for example for an
emergency admission:

	(AXPLContext level: #simple) & AXPLContext requiredOnly.
"
Class {
	#name : 'AXPLRequiredOnlyContext',
	#superclass : 'AXPLContext',
	#category : 'AXPL-Core',
	#package : 'AXPL-Core'
}

{ #category : 'testing' }
AXPLRequiredOnlyContext >> accepts: aDescription [
	^ aDescription isRequired and: [ aDescription isHiddenByPsi not ]
]

{ #category : 'accessing' }
AXPLRequiredOnlyContext >> label [
	^ 'Champs obligatoires seulement'
]

{ #category : 'explaining' }
AXPLRequiredOnlyContext >> reasonForHiding: aDescription [
	aDescription isHiddenByPsi ifTrue: [ ^ 'masqué à la demande' ].
	^ 'champ facultatif, masqué par le contexte « Champs obligatoires seulement »'
]
