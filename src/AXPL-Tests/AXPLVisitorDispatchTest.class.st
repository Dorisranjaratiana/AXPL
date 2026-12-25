"
Tests of the ⑦ dispatch acceptAXPLVisitor: (regression: SimpleRene's native
acceptSimpleReneVisitor: has no ^ and therefore does not return the value
produced by the visitor) and of the abstract AXPLVisitor / AXPLSpecVisitor
hierarchy.
"
Class {
	#name : 'AXPLVisitorDispatchTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'container'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLVisitorDispatchTest >> setUp [
    super setUp.
    client := ClientHopital new.
    container := client class descriptionForAXPL.
]

{ #category : 'tests' }
AXPLVisitorDispatchTest >> testAcceptAXPLVisitorDispatch [
    "⑦ Each type of description must dispatch to the right visitor method AND return
    its return value. Regression: SimpleRene's native acceptSimpleReneVisitor:
    has no ^ and therefore does not return the widget built by the visitor (bug
    fixed)."
    | probe |
    probe := AXPLVisitorProbe new.
    self
        assert: ((SRStringDescription new accessor: #nom; yourself) acceptAXPLVisitor: probe)
        equals: #stringVisited.
    self
        assert: ((SRNumberDescription new accessor: #age; yourself) acceptAXPLVisitor: probe)
        equals: #numberVisited.
    self
        assert: ((SRBooleanDescription new accessor: #isUrgent; yourself) acceptAXPLVisitor: probe)
        equals: #booleanVisited.
    self
        assert: ((SRDateDescription new accessor: #dateAdmission; yourself) acceptAXPLVisitor: probe)
        equals: #dateVisited.
    self
        assert: ((SRSingleOptionDescription new accessor: #sexe; options: #('a' 'b'); yourself) acceptAXPLVisitor: probe)
        equals: #singleOptionVisited.
    self
        assert: (container acceptAXPLVisitor: probe)
        equals: #priorityContainerVisited.
]

{ #category : 'tests' }
AXPLVisitorDispatchTest >> testAXPLSpecVisitorEstUnAXPLVisitor [
    "Prepares the port to other targets (web, JSON...): AXPLSpecVisitor is only one
    concrete implementation of the abstract contract AXPLVisitor, which itself
    depends on no UI toolkit."
    self assert: (AXPLSpecVisitor inheritsFrom: AXPLVisitor).
    self
        should: [ AXPLVisitor new visitStringDescription: SRStringDescription new ]
        raise: Error.
]

{ #category : 'tests' }
AXPLVisitorDispatchTest >> testContratDeConstructionCommunAuxVisiteurs [
    "Spec2 and JSON are built the same way: business object + level.
    AXPLSpecVisitor no longer reads the level from the window."
    { AXPLSpecVisitor. AXPLJsonVisitor } do: [ :visitorClass |
        | visitor |
        visitor := visitorClass on: client level: #base.
        self assert: visitor targetObject equals: client.
        self assert: visitor level equals: #base ].
]

{ #category : 'tests' }
AXPLVisitorDispatchTest >> testPasswordAUnDispatchDedie [
    "Without a dedicated dispatch, a password inherited visitStringDescription:
    (shown in clear, returned in clear to the web)."
    self
        assert: ((SRPasswordDescription new accessor: #nom; yourself) acceptAXPLVisitor: AXPLVisitorProbe new)
        equals: #passwordVisited.
]

{ #category : 'tests' }
AXPLVisitorDispatchTest >> testTypeNonSupporteRefuseClairement [
    "A type the framework cannot render must fail with a message, not become a text
    field that never saves anything."
    | visitor |
    visitor := AXPLJsonVisitor on: client level: #simple.
    {
        SRTimeDescription new label: 'Heure'; accessor: #nom; yourself.
        SRSymbolDescription new label: 'Code'; accessor: #nom; yourself.
        SRMultipleOptionDescription new label: 'Tags'; accessor: #nom; yourself
    } do: [ :desc |
        self should: [ desc acceptAXPLVisitor: visitor ] raise: Error ].
]

{ #category : 'tests' }
AXPLVisitorDispatchTest >> testCommitNEcritQueLesSaisiesValidesEtPrevientToujours [
    "Regression: a refused input was silently refused, and only text and number were
    validated before writing."
    | visitor messages age admission dateAvant |
    visitor := AXPLJsonVisitor on: client level: #simple.
    messages := OrderedCollection new.
    visitor whenValidationChangedDo: [ :desc :message | messages add: message ].
    age := container children detect: [ :d | d label = 'Âge' ].
    client age: 30.
    self assert: (visitor commit: -5 for: age) notNil.
    self assert: client age equals: 30.
    self assert: (visitor commit: 40 for: age) isNil.
    self assert: client age equals: 40.
    admission := container children detect: [ :d | d label = 'Date d''Admission' ].
    dateAvant := client dateAdmission.
    self assert: (visitor commit: 'pas une date' for: admission) notNil.
    self assert: client dateAdmission equals: dateAvant.
    self assert: messages size equals: 3.
    self assert: messages first notNil.
    self assert: messages second isNil.
]
