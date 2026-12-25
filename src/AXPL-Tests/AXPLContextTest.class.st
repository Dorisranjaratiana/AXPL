"
Tests of the context hierarchy: AXPLContext and its subclasses
AXPLLevelContext, AXPLRequiredOnlyContext, AXPLCompositeContext: which fields
each shows, and why it hides the others (②).
"
Class {
	#name : 'AXPLContextTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'framework'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLContextTest >> setUp [
	super setUp.
	client := ClientHopital new.
	framework := AXPLFramework for: client
]

{ #category : 'private' }
AXPLContextTest >> labelsIn: aContext [
	^ ((framework visibleFieldsIn: aContext) collect: [ :d | d label ]) asArray
]

{ #category : 'tests' }
AXPLContextTest >> testHierarchie [
	self assert: AXPLContext isAbstract.
	{ AXPLLevelContext. AXPLRequiredOnlyContext. AXPLCompositeContext } do: [ :each |
		self assert: (each inheritsFrom: AXPLContext).
		self deny: each isAbstract ]
]

{ #category : 'tests' }
AXPLContextTest >> testLeContexteDeNiveauEstLeFiltrageHistorique [
	"Nothing changes for the levels: same result as visibleFieldsAt:."
	AXPLFormBuilder levels do: [ :lvl |
		self
			assert: (self labelsIn: (AXPLContext level: lvl))
			equals: ((framework visibleFieldsAt: lvl) collect: [ :d | d label ]) asArray ]
]

{ #category : 'tests' }
AXPLContextTest >> testNiveauInconnuRefuse [
	self should: [ AXPLContext level: #inconnu ] raise: Error
]

{ #category : 'tests' }
AXPLContextTest >> testObligatoiresSeulementEnleveLesChampsOptionnels [
	"A context removes optional descriptions."
	| context |
	context := AXPLContext requiredOnly.
	self assert: ((framework visibleFieldsIn: context) allSatisfy: [ :d | d isRequired ]).
	self assert: ((framework hiddenFieldsIn: context) allSatisfy: [ :d | d isRequired not ]).
	self assert: ((self labelsIn: context) includes: 'Nom').
	self deny: ((self labelsIn: context) includes: 'Sexe').
]

{ #category : 'tests' }
AXPLContextTest >> testCompositionDeContextes [
	"Simple + required only: the required fields of the Simple level."
	| context attendu |
	context := (AXPLContext level: #simple) & AXPLContext requiredOnly.
	self assert: (context isKindOf: AXPLCompositeContext).
	attendu := ((framework visibleFieldsAt: #simple) select: [ :d | d isRequired ])
		collect: [ :d | d label ].
	self assert: (self labelsIn: context) equals: attendu asArray.
	self assert: context explanationLevel equals: #simple.
	self assert: context label equals: 'Niveau Simple + Champs obligatoires seulement'.
]

{ #category : 'tests' }
AXPLContextTest >> testUneCompositionSeCompose [
	| context |
	context := (AXPLContext level: #expert) & AXPLContext requiredOnly & (AXPLContext level: #simple).
	self assert: context contexts size equals: 3.
	self
		assert: (self labelsIn: context)
		equals: (self labelsIn: (AXPLContext level: #simple) & AXPLContext requiredOnly).
]

{ #category : 'tests' }
AXPLContextTest >> testChaqueContexteDitPourquoiIlMasque [
	"② The reason given is that of the context that hides the field."
	| allergies sexe context |
	allergies := framework psiEngine readDescription: 'Allergies'.
	sexe := framework psiEngine readDescription: 'Sexe'.
	self
		assert: ((AXPLContext level: #simple) reasonForHiding: allergies)
		equals: 'visible à partir du niveau Expert'.
	self assert: ((AXPLContext requiredOnly reasonForHiding: sexe) includesSubstring: 'facultatif').
	context := (AXPLContext level: #simple) & AXPLContext requiredOnly.
	self assert: (context reasonForHiding: allergies) equals: 'visible à partir du niveau Expert'.
	self assert: ((context reasonForHiding: sexe) includesSubstring: 'facultatif').
]

{ #category : 'tests' }
AXPLContextTest >> testLesChampsPsiSuiventLesContextes [
	"A field created by Ψ is filtered like the others (here: optional)."
	framework psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
	self assert: ((self labelsIn: (AXPLContext level: #simple)) includes: 'Note interne').
	self deny: ((self labelsIn: (AXPLContext level: #simple) & AXPLContext requiredOnly) includes: 'Note interne').
]

{ #category : 'tests' }
AXPLContextTest >> testUnNouveauContexteSansToucherAuFramework [
	"Extensibility: a context written on the fly (here Date fields) works without
	modifying AXΨL."
	| context |
	context := AXPLContextDatesOnly new.
	self assert: (self labelsIn: context) equals: #( 'Date d''Admission' ).
	self assert: ((framework hiddenFieldsIn: context) size) equals: framework metaContainer children size - 1.
]
