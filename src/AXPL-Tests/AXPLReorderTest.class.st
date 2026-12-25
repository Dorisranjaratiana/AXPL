"
Tests du réordonnancement des champs par Ψ (point 13) : monter ou
descendre un champ d'une place change sa priorité, l'ordre du formulaire
suit, la modification est tracée, annulable, enregistrée dans la
personnalisation et rejouée à l'ouverture.
"
Class {
	#name : 'AXPLReorderTest',
	#superclass : 'TestCase',
	#instVars : [
		'app',
		'client',
		'engine'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLReorderTest >> setUp [
	super setUp.
	client := ClientHopital new.
	app := AXPLFormApp new.
	app targetObject: client.
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	engine := app psiEngine.
	engine author: 'Doris'.
	engine clock: [ DateAndTime year: 2027 month: 3 day: 14 hour: 9 minute: 5 second: 0 ]
]

{ #category : 'private' }
AXPLReorderTest >> firstLabels: anInteger [
	^ (engine labels first: anInteger) asArray
]

{ #category : 'private' }
AXPLReorderTest >> visibleLabelsAt: aLevel [
	^ ((app framework visibleFieldsAt: aLevel) collect: [ :each | each label ]) asArray
]

{ #category : 'tests' }
AXPLReorderTest >> testMonterEchangeAvecLeVoisinDuDessus [
	self assert: (self firstLabels: 3) equals: #( 'Nom' 'Prénom' 'Âge' ).
	engine moveUp: 'Prénom'.
	self assert: (self firstLabels: 3) equals: #( 'Prénom' 'Nom' 'Âge' ).
	self assert: (self visibleLabelsAt: #simple) first equals: 'Prénom'.
	self assert: ((engine readDescription: 'Prénom') priority) < ((engine readDescription: 'Nom') priority)
]

{ #category : 'tests' }
AXPLReorderTest >> testDescendreEchangeAvecLeVoisinDuDessous [
	engine moveDown: 'Nom'.
	self assert: (self firstLabels: 3) equals: #( 'Prénom' 'Nom' 'Âge' ).
	engine moveDown: 'Nom'.
	self assert: (self firstLabels: 3) equals: #( 'Prénom' 'Âge' 'Nom' )
]

{ #category : 'tests' }
AXPLReorderTest >> testAuxBordsRienNeBouge [
	| before |
	before := engine labels.
	self deny: (engine canMove: 'Nom' by: -1).
	self deny: (engine canMove: engine labels last by: 1).
	self deny: (engine canMove: 'Inconnu' by: 1).
	engine moveUp: 'Nom'.
	engine moveDown: engine labels last.
	self assert: engine labels equals: before.
	self assert: engine events isEmpty
]

{ #category : 'tests' }
AXPLReorderTest >> testUnChampCreeParPsiSeDeplaceAussi [
	"Un champ créé par Ψ arrive en fin de formulaire ; il peut remonter
	même si sa priorité était celle d'un autre champ."
	| last |
	engine createField: 'Note interne' type: SRStringDescription level: #simple.
	self assert: engine labels last equals: 'Note interne'.
	last := engine labels at: engine labels size - 1.
	engine moveUp: 'Note interne'.
	self assert: (engine labels last: 2) asArray equals: { 'Note interne'. last }.
	(engine labels size - 2) timesRepeat: [ engine moveUp: 'Note interne' ].
	self assert: engine labels first equals: 'Note interne'.
	self assert: (engine labels collect: [ :each | (engine readDescription: each) priority ]) asSet size
		equals: engine labels size
]

{ #category : 'tests' }
AXPLReorderTest >> testLeDeplacementSAnnule [
	| before |
	before := engine labels.
	engine moveUp: 'Prénom'.
	engine moveDown: 'Âge'.
	engine undoLast.
	engine undoLast.
	self assert: engine labels equals: before
]

{ #category : 'tests' }
AXPLReorderTest >> testLeDeplacementEstTraceEtRaconte [
	| event |
	engine moveUp: 'Prénom'.
	event := engine events last.
	self assert: (event at: #op) equals: #move.
	self assert: (event at: #id) equals: #prenom.
	self assert: (event at: #old) equals: 2.
	self assert: (event at: #new) equals: 1.
	self assert: (event at: #neighbor) equals: #nom.
	self assert: (engine traceText includesSubstring: 'Monté : Prénom').
	self
		assert: (engine historySentencesOf: (engine readDescription: 'Prénom')) last
		equals: 'monté d''une place, avant « Nom » (place 2 → 1) le 14/03/2027 à 09:05'.
	engine moveDown: 'Prénom'.
	self assert: ((engine historySentencesOf: (engine readDescription: 'Prénom')) last
		beginsWith: 'descendu d''une place, après « Nom » (place 1 → 2)')
]

{ #category : 'tests' }
AXPLReorderTest >> testLOrdreEstRejoueALOuverture [
	"L'ordre fait partie de la personnalisation : un autre dossier, ou le
	même rouvert, l'a aussi."
	| autre order |
	engine moveUp: 'Prénom'.
	engine createField: 'Note interne' type: SRStringDescription level: #simple.
	engine moveUp: 'Note interne'.
	order := engine labels.
	app saveDossierAs: 'patient1'.
	autre := AXPLFormApp new.
	autre targetObject: ClientHopital new.
	autre dossiersDirectory: app dossiersDirectory.
	autre loadSavedCustomization.
	self assert: autre psiEngine labels equals: order.
	autre openDossier: 'patient1'.
	self assert: autre psiEngine labels equals: order.
	self assert: (AXPLFramework fromStonString: app framework stonString) psiEngine labels equals: order
]

{ #category : 'tests' }
AXPLReorderTest >> testLesCommandesMonterEtDescendre [
	| monter descendre |
	app levelDropList selectItem: #expert.
	monter := (AXPLMoveUpFieldCommand on: (engine readDescription: 'Nom')) context: app.
	descendre := (AXPLMoveDownFieldCommand on: (engine readDescription: 'Nom')) context: app.
	self deny: monter canBeExecuted.
	self assert: descendre canBeExecuted.
	descendre execute.
	self assert: (self firstLabels: 2) equals: #( 'Prénom' 'Nom' ).
	self assert: monter canBeExecuted.
	"Hors du niveau le plus privilégié, pas de Ψ."
	app levelDropList selectItem: #simple.
	self deny: monter canBeExecuted
]
