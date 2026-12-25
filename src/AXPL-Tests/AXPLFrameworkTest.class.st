"
Tests of the AXPLFramework facade: derivation of the metaContainer, filtering ①
by level, and uniqueness of the Ψ instance over the lifetime of the facade
(never recreated between two calls to visibleFieldsAt:, unlike the old code,
which recreated an AXPLReflexivityEngine for each caller).
"
Class {
	#name : 'AXPLFrameworkTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'framework'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLFrameworkTest >> setUp [
    super setUp.
    client := ClientHopital new.
    framework := AXPLFramework for: client.
]

{ #category : 'tests' }
AXPLFrameworkTest >> testForDeriveLeMetaContainerDepuisTargetObject [
    self assert: framework targetObject equals: client.
    self assert: framework metaContainer equals: client class descriptionForAXPL.
]

{ #category : 'tests' }
AXPLFrameworkTest >> testVisibleFieldsAtFiltreParNiveau [
    | resultSimple resultExpert |
    resultSimple := framework visibleFieldsAt: #simple.
    resultExpert := framework visibleFieldsAt: #expert.
    self assert: (resultSimple allSatisfy: [ :d | d level = #simple ]).
    self assert: resultExpert size > resultSimple size.
]

{ #category : 'tests' }
AXPLFrameworkTest >> testPsiEngineEstUneInstanceUniqueReutilisee [
    "Unlike the old code (each caller created its own AXPLReflexivityEngine), the
    facade keeps THE SAME instance between two calls, a condition needed for the
    Ψ traceLog to accumulate the complete history rather than losing part of it."
    | engineFirstCall engineSecondCall |
    engineFirstCall := framework psiEngine.
    framework visibleFieldsAt: #simple.
    engineSecondCall := framework psiEngine.
    self assert: engineFirstCall == engineSecondCall.
]

{ #category : 'tests' }
AXPLFrameworkTest >> testPsiEngineOpereSurLeMemeMetaContainer [
    | desc |
    framework psiEngine createField: 'Note interne' type: SRStringDescription level: #expert.
    desc := framework metaContainer children detect: [ :d | d label = 'Note interne' ] ifNone: [ nil ].
    self assert: desc notNil.
]

{ #category : 'tests' }
AXPLFrameworkTest >> testHiddenFieldsAtEstLeComplementDeVisibleFieldsAt [
    AXPLFormBuilder levels do: [ :lvl |
        | visible hidden |
        visible := framework visibleFieldsAt: lvl.
        hidden := framework hiddenFieldsAt: lvl.
        self assert: visible size + hidden size equals: framework metaContainer children size.
        self deny: (hidden anySatisfy: [ :d | visible includes: d ]) ].
    self assert: (framework hiddenFieldsAt: AXPLFormBuilder mostPrivilegedLevel) isEmpty.
]
