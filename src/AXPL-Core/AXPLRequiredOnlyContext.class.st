"
Contexte qui enlève les descriptions optionnelles : seuls les champs
obligatoires (beRequired) sont montrés. Combiné à un niveau, il donne un formulaire minimal, par
exemple pour une admission en urgence :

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
