"
Tests of AXPLFormBuilder (①): adaptive filtering by level, and the two error
paths that must fail clearly rather than behave silently (missing
metaContainer, invalid level).
"
Class {
	#name : 'AXPLFormBuilderTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'container',
		'builder'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLFormBuilderTest >> setUp [
    super setUp.
    client := ClientHopital new.
    container := client class descriptionForAXPL.
    builder := AXPLFormBuilder new
        targetObject: client;
        metaContainer: container;
        yourself.
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testErreurMetaContainerNonInitialise [
    "build without a metaContainer signals an explicit error rather than silently
    crashing further on."
    | builderSansContainer |
    builderSansContainer := AXPLFormBuilder new
        targetObject: client;
        userLevel: #simple;
        yourself.
    self should: [ builderSansContainer build ] raise: Error.
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testFiltragBase [
    "In base mode, simple AND base fields are visible, never expert"
    | result |
    builder userLevel: #base.
    result := builder build.
    self assert: result notEmpty.
    self assert: (result allSatisfy: [ :d | d level = #simple or: [ d level = #base ] ]).
    self deny: (result anySatisfy: [ :d | d level = #expert ]).
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testFiltragExpert [
    "In expert mode, all fields are visible"
    | resultSimple resultExpert |
    builder userLevel: #simple.
    resultSimple := builder build.
    builder userLevel: #expert.
    resultExpert := builder build.
    self assert: resultExpert size > resultSimple size.
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testFiltragSimple [
    "In simple mode, only #simple fields are visible"
    | result |
    builder userLevel: #simple.
    result := builder build.
    self assert: result notEmpty.
    self assert: (result allSatisfy: [ :d | d level = #simple ]).
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testNiveauInvalideLeveUneErreur [
    "A level that is neither #simple, nor #base, nor #expert must fail clearly
    rather than be silently treated as #simple; important as soon as the level
    comes from outside (file, input, another program)."
    self should: [ builder userLevel: #inconnu ] raise: Error.
]

{ #category : 'running' }
AXPLFormBuilderTest >> tearDown [
    AXPLFormBuilder resetLevels.
    super tearDown.
]

{ #category : 'private' }
AXPLFormBuilderTest >> containerAvecNiveaux: aCollectionOfLevels [
    | c |
    c := SRPriorityContainer new.
    aCollectionOfLevels doWithIndex: [ :lvl :i |
        c add: (SRStringDescription new
            label: 'Champ ' , lvl;
            accessor: #nom;
            priority: i * 10;
            level: lvl;
            yourself) ].
    ^ c
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testNiveauxParDefaut [
    self assert: AXPLFormBuilder levels equals: #( #simple #base #expert ).
    self assert: AXPLFormBuilder mostPrivilegedLevel equals: #expert.
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testNiveauxConfigurablesSansModifierLeFramework [
    "A 4th level is added by configuration; the filtering follows the rank."
    AXPLFormBuilder levels: #( #visiteur #simple #base #expert ).
    builder metaContainer: (self containerAvecNiveaux: #( #visiteur #simple #expert )).
    builder userLevel: #visiteur.
    self assert: builder build size equals: 1.
    builder userLevel: #simple.
    self assert: builder build size equals: 2.
    builder userLevel: #base.
    self assert: builder build size equals: 2.
    builder userLevel: #expert.
    self assert: builder build size equals: 3.
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testChampDeNiveauInconnuVuSeulementParLePlusPrivilegie [
    "A typo in descriptionForAXPL must never expose a field to the lower levels."
    builder metaContainer: (self containerAvecNiveaux: #( #simple #exprt )).
    builder userLevel: #base.
    self assert: builder build size equals: 1.
    builder userLevel: #expert.
    self assert: builder build size equals: 2.
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testConfigurationDeNiveauxInvalideRefusee [
    self should: [ AXPLFormBuilder levels: #() ] raise: Error.
    self should: [ AXPLFormBuilder levels: #( #simple #simple ) ] raise: Error.
    self assert: AXPLFormBuilder levels equals: #( #simple #base #expert ).
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testPsiValideContreLesNiveauxConfigures [
    | engine |
    AXPLFormBuilder levels: #( #visiteur #simple #base #expert ).
    engine := AXPLReflexivityEngine new metaContainer: container; yourself.
    engine setLevel: #visiteur ofDescription: 'Nom'.
    self assert: (engine readDescription: 'Nom') level equals: #visiteur.
    self should: [ engine setLevel: #inconnu ofDescription: 'Nom' ] raise: Error.
]

{ #category : 'tests' }
AXPLFormBuilderTest >> testNiveauRequisPourVoirUnChamp [
    | desc |
    desc := container children detect: [ :d | d label = 'Allergies' ].
    self assert: (AXPLFormBuilder requiredLevelFor: desc) equals: #expert.
    desc level: #exprt.
    self assert: (AXPLFormBuilder requiredLevelFor: desc) equals: #expert.
]
