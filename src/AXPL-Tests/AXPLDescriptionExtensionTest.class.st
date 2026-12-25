"
Tests of the AXPL extensions on SimpleRene's real classes (SRDescription and
subclasses): contextual explanation ② per level, and default level of a fresh
description.
"
Class {
	#name : 'AXPLDescriptionExtensionTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'container'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLDescriptionExtensionTest >> setUp [
    super setUp.
    client := ClientHopital new.
    container := client class descriptionForAXPL.
]

{ #category : 'tests' }
AXPLDescriptionExtensionTest >> testExplicationContextuelle [
    "② Each field carries a String explanation according to the level"
    | desc |
    desc := container children first.
    self assert: (desc commentFor: #simple) isString.
    self assert: (desc commentFor: #base) isString.
    self assert: (desc commentFor: #expert) isString.
]

{ #category : 'tests' }
AXPLDescriptionExtensionTest >> testNiveauParDefaut [
    "A fresh description, without an explicit level:, must be #simple (fallback
    value in SRDescription >> level, AXPL extension)."
    self assert: SRStringDescription new level equals: #simple.
]

{ #category : 'tests' }
AXPLDescriptionExtensionTest >> testMessageDeValidationDeSimpleRene [
    | age |
    age := container children detect: [ :d | d label = 'Âge' ].
    self assert: (age validationMessageFor: 42) isNil.
    self assert: (age validationMessageFor: -5) notNil.
    self assert: (age validationMessageFor: -5) asString notEmpty.
]
