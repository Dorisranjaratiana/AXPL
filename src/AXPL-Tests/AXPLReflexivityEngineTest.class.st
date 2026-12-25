"
Tests of the Ψ reflexivity engine (AXPLReflexivityEngine): reading ③,
intercession ④⑥⑨, synchronization of the explanation ⑤ and traceability [t].
"
Class {
	#name : 'AXPLReflexivityEngineTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'container',
		'engine'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLReflexivityEngineTest >> setUp [
    super setUp.
    client := ClientHopital new.
    container := client class descriptionForAXPL.
    engine := AXPLReflexivityEngine new
        metaContainer: container;
        yourself.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testCreationChampSelectionPsi [
    "⑥ Ψ can create a choice field (SRSingleOptionDescription)"
    | desc |
    desc := engine createSelectionField: 'Groupe sanguin' options: #('A' 'B' 'AB' 'O') level: #base.
    self assert: desc options equals: #('A' 'B' 'AB' 'O').
    self assert: (container children includes: desc).
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testCreationEtSuppressionChampPsi [
    "⑥ Ψ can create an entirely new field, use it, then remove it"
    | desc |
    desc := engine createField: 'Note interne' type: SRStringDescription level: #expert.
    self assert: (engine readDescription: 'Note interne') notNil.
    self assert: desc level equals: #expert.

    "The created field has no dedicated instance variable: its value lives in
    #properties, accessible through the description's accessor."
    desc write: 'Suivi attentif' to: client.
    self assert: (desc read: client) equals: 'Suivi attentif'.

    engine removeField: 'Note interne'.
    self assert: (engine readDescription: 'Note interne') isNil.
    self deny: (container children includes: desc).
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testCreationChampDoublonRefusee [
    "⑥ readDescription: only returns the first field found by label; a duplicate
    would make the second one unreachable for Ψ. Creating a field with a label
    already taken must be refused, not silent."
    engine createField: 'Note interne' type: SRStringDescription level: #expert.
    self
        should: [ engine createField: 'Note interne' type: SRStringDescription level: #base ]
        raise: Error.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testRelabelChampInexistantNeFaitRien [
    "Ψ must not silently break anything when given a label that does not exist:
    neither modification nor phantom entry in the trace."
    engine relabelDescription: 'ChampInexistant' to: 'Nouveau'.
    self assert: engine traceLog isEmpty.
    self assert: (engine readDescription: 'Nouveau') isNil.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testSupprimerChampInexistantNeFaitRien [
    | tailleAvant |
    tailleAvant := container children size.
    engine removeField: 'ChampInexistant'.
    self assert: container children size equals: tailleAvant.
    self assert: engine traceLog isEmpty.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testChangementNiveauPsi [
    "④⑨ Ψ changes the level of an existing field at run time"
    | desc |
    desc := engine readDescription: 'Allergies'.
    self assert: desc level equals: #expert.

    engine setLevel: #simple ofDescription: 'Allergies'.
    self assert: desc level equals: #simple.
    self assert: (engine traceLog last value includesSubstring: 'Allergies').
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testIntercessionPsi [
    "④ Ψ renames a field at run time"
    engine relabelDescription: 'Allergies' to: 'Risques Anaphylactiques'.
    self assert: (engine readDescription: 'Risques Anaphylactiques') notNil.
    self assert: (engine readDescription: 'Allergies') isNil.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testLecturePsi [
	 "③ Ψ can read any description by its label"

	 | desc |
	 desc := engine readDescription: 'Nom'.
	 self assert: desc notNil.
	 self assert: desc label equals: 'Nom'
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testSynchronisationExplication [
	 "⑤ After an intercession, the explanation is updated"

	 | desc |
	 engine relabelDescription: 'Allergies' to: 'Risques Anaphylactiques'.
	 engine
		 updateExplanation: 'Risques Anaphylactiques'
		 forLevel: #expert
		 with: 'Terme clinique normalisé.'.
	 desc := engine readDescription: 'Risques Anaphylactiques'.
	 self
		 assert: (desc commentFor: #expert)
		 equals: 'Terme clinique normalisé.'
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testTracabilite [
	 "[t] Each intercession is timestamped in the traceLog"

	 engine relabelDescription: 'Nom' to: 'Identifiant'.
	 engine relabelDescription: 'Prénom' to: 'Alias'.
	 self assert: engine traceLog size equals: 2.
	 self assert: (engine traceLog first key isKindOf: DateAndTime).
	 self assert: (engine traceLog first value includesSubstring: 'Nom')
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testRenommageConserveLesExplicationsGraduees [
    "Regression: relabelDescription:to: replaced the Dictionary of per-level
    explanations (②) with a technical String; after a renaming, every level
    displayed 'Champ : ... | Niveau : ...'."
    | desc simpleAvant expertAvant |
    desc := engine readDescription: 'Allergies'.
    simpleAvant := desc commentFor: #simple.
    expertAvant := desc commentFor: #expert.
    engine relabelDescription: 'Allergies' to: 'Risques Anaphylactiques'.
    self assert: (desc commentFor: #simple) equals: simpleAvant.
    self assert: (desc commentFor: #expert) equals: expertAvant.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testRenommageVersLabelExistantRefuse [
    "Regression: renaming 'Nom' to 'Prénom' created two 'Prénom' fields, the second
    becoming unreachable for readDescription:."
    self
        should: [ engine relabelDescription: 'Nom' to: 'Prénom' ]
        raise: Error.
    self assert: (engine readDescription: 'Nom') notNil.
    self assert: ((container children select: [ :d | d label = 'Prénom' ]) size) equals: 1.
    self assert: engine traceLog isEmpty.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testRenommageVersLeMemeLabelNeFaitRien [
    engine relabelDescription: 'Nom' to: 'Nom'.
    self assert: (engine readDescription: 'Nom') notNil.
    self assert: engine traceLog isEmpty.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testNiveauInvalideRefuseParPsi [
    "Regression: an unknown level made the field invisible everywhere except in
    #expert, with no error."
    | tailleAvant |
    tailleAvant := container children size.
    self should: [ engine setLevel: #inconnu ofDescription: 'Allergies' ] raise: Error.
    self should: [ engine createField: 'X' type: SRStringDescription level: #inconnu ] raise: Error.
    self should: [ engine createSelectionField: 'Y' options: #('a') level: #inconnu ] raise: Error.
    self should: [ engine updateExplanation: 'Nom' forLevel: #inconnu with: 'texte' ] raise: Error.
    self assert: (engine readDescription: 'Allergies') level equals: #expert.
    self assert: container children size equals: tailleAvant.
    self assert: engine traceLog isEmpty.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testCreationAvecExplicationPsi [
    "⑥② A field created by Ψ has its explanation from creation, at every level, like
    the fields declared in descriptionForAXPL."
    | desc |
    desc := engine
        createField: 'Note interne'
        type: SRStringDescription
        level: #base
        explanation: 'Remarque libre du soignant.'.
    AXPLFormBuilder levels do: [ :lvl |
        self assert: (desc commentFor: lvl) equals: 'Remarque libre du soignant.' ].
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testCreationChampSelectionAvecExplicationPsi [
    | desc |
    desc := engine
        createSelectionField: 'Groupe sanguin'
        options: #('A' 'B' 'AB' 'O')
        level: #base
        explanation: 'Indispensable avant une transfusion.'.
    self assert: (desc commentFor: #expert) equals: 'Indispensable avant une transfusion.'.
    self assert: desc options equals: #('A' 'B' 'AB' 'O').
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testCreationSansExplicationPsi [
    "Optional explanation: absent or empty, the field has no help (and no stray text
    such as 'nil')."
    self
        assert: ((engine createField: 'A' type: SRStringDescription level: #base) commentFor: #base)
        equals: ''.
    self
        assert: ((engine createField: 'B' type: SRStringDescription level: #base explanation: '') commentFor: #base)
        equals: ''.
    self assert: engine traceLog size equals: 2.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testExplicationDUnNiveauConserveLesAutres [
    "Regression: updateExplanation:forLevel:with: replaced a common help (String)
    with a Dictionary containing ONLY the modified level; the other levels lost
    their explanation."
    | desc |
    desc := engine
        createField: 'Note interne'
        type: SRStringDescription
        level: #simple
        explanation: 'Aide commune.'.
    engine updateExplanation: 'Note interne' forLevel: #expert with: 'Aide experte.'.
    self assert: (desc commentFor: #expert) equals: 'Aide experte.'.
    self assert: (desc commentFor: #simple) equals: 'Aide commune.'.
    self assert: (desc commentFor: #base) equals: 'Aide commune.'.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testExplicationDUnNiveauSurUnChampDeclare [
    "On a declared field (Dictionary per level), only the targeted level changes."
    | desc simpleAvant |
    desc := engine readDescription: 'Nom'.
    simpleAvant := desc commentFor: #simple.
    engine updateExplanation: 'Nom' forLevel: #expert with: 'Nom de naissance (état civil).'.
    self assert: (desc commentFor: #expert) equals: 'Nom de naissance (état civil).'.
    self assert: (desc commentFor: #simple) equals: simpleAvant.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testExplicationPourTousLesNiveaux [
    | desc |
    engine updateExplanation: 'Nom' with: 'Nom de famille du patient.'.
    desc := engine readDescription: 'Nom'.
    AXPLFormBuilder levels do: [ :lvl |
        self assert: (desc commentFor: lvl) equals: 'Nom de famille du patient.' ].
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testExplicationTracee [
    "[t] Changing an explanation is an intercession like the others."
    engine updateExplanation: 'Nom' forLevel: #base with: 'texte'.
    self assert: (engine traceLog last key isKindOf: DateAndTime).
    self assert: (engine traceLog last value includesSubstring: 'Explication').
    self assert: (engine traceLog last value includesSubstring: 'Nom').
    engine updateExplanation: 'Prénom' with: 'texte'.
    self assert: engine traceLog size equals: 2.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testExplicationChampInexistantNeFaitRien [
    engine updateExplanation: 'ChampInexistant' forLevel: #base with: 'texte'.
    engine updateExplanation: 'ChampInexistant' with: 'texte'.
    self assert: engine traceLog isEmpty.
]

{ #category : 'tests' }
AXPLReflexivityEngineTest >> testExplicationDUnChampPsiSurvitAuxIntercessions [
    "The help stays attached to the field when Ψ renames it or changes its level."
    | desc |
    desc := engine
        createField: 'Note interne'
        type: SRStringDescription
        level: #expert
        explanation: 'Réservé à l''équipe soignante.'.
    engine relabelDescription: 'Note interne' to: 'Note clinique'.
    engine setLevel: #base ofDescription: 'Note clinique'.
    self assert: (desc commentFor: #base) equals: 'Réservé à l''équipe soignante.'.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testRienAAnnuler [
    self deny: engine canUndo.
    self assert: engine lastUndoableChange isNil.
    self should: [ engine undoLast ] raise: Error.
    self assert: engine traceLog isEmpty.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testAnnulerUneCreation [
    | annule |
    engine createField: 'Note interne' type: SRStringDescription level: #base.
    self assert: engine canUndo.
    annule := engine undoLast.
    self assert: annule equals: 'Création : Note interne'.
    self assert: (engine readDescription: 'Note interne') isNil.
    self deny: engine canUndo.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testAnnulerUneSuppressionRestaureLeChampASaPlace [
    "The same description object comes back, at the same position, with its level
    and graded explanations."
    | desc position |
    desc := engine readDescription: 'Allergies'.
    position := container children indexOf: desc.
    engine removeField: 'Allergies'.
    self assert: (engine readDescription: 'Allergies') isNil.
    engine undoLast.
    self assert: (engine readDescription: 'Allergies') identicalTo: desc.
    self assert: (container children indexOf: desc) equals: position.
    self assert: desc level equals: #expert.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testAnnulerUnRenommage [
    engine relabelDescription: 'Nom' to: 'Identifiant'.
    engine undoLast.
    self assert: (engine readDescription: 'Nom') notNil.
    self assert: (engine readDescription: 'Identifiant') isNil.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testAnnulerUnChangementDeNiveau [
    engine setLevel: #simple ofDescription: 'Allergies'.
    engine undoLast.
    self assert: (engine readDescription: 'Allergies') level equals: #expert.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testAnnulerUneExplicationDeNiveau [
    "The explanations Dictionary is modified in place: undo must restore the old
    text, not the new one."
    | desc avant |
    desc := engine readDescription: 'Nom'.
    avant := AXPLFormBuilder levels collect: [ :lvl | desc commentFor: lvl ].
    engine updateExplanation: 'Nom' forLevel: #expert with: 'Nouveau texte.'.
    engine undoLast.
    self assert: (AXPLFormBuilder levels collect: [ :lvl | desc commentFor: lvl ]) equals: avant.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testAnnulerUneExplicationRemetLAideCommune [
    | desc |
    desc := engine
        createField: 'Note interne'
        type: SRStringDescription
        level: #simple
        explanation: 'Aide commune.'.
    engine updateExplanation: 'Note interne' forLevel: #expert with: 'Aide experte.'.
    engine undoLast.
    AXPLFormBuilder levels do: [ :lvl |
        self assert: (desc commentFor: lvl) equals: 'Aide commune.' ].
    engine updateExplanation: 'Note interne' with: 'Autre aide.'.
    engine undoLast.
    AXPLFormBuilder levels do: [ :lvl |
        self assert: (desc commentFor: lvl) equals: 'Aide commune.' ].
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testAnnulationsSuccessivesDansLOrdreInverse [
    | desc |
    desc := engine createField: 'Note interne' type: SRStringDescription level: #expert.
    engine relabelDescription: 'Note interne' to: 'Note clinique'.
    engine setLevel: #simple ofDescription: 'Note clinique'.
    self assert: engine lastUndoableChange equals: 'Niveau : Note clinique → simple'.
    engine undoLast.
    self assert: desc level equals: #expert.
    self assert: desc label equals: 'Note clinique'.
    engine undoLast.
    self assert: desc label equals: 'Note interne'.
    engine undoLast.
    self assert: (engine readDescription: 'Note interne') isNil.
    self deny: engine canUndo.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testAnnulationTracee [
    "[t] The undo is itself a timestamped intercession."
    engine relabelDescription: 'Nom' to: 'Identifiant'.
    engine undoLast.
    self assert: engine traceLog size equals: 2.
    self assert: (engine traceLog last key isKindOf: DateAndTime).
    self assert: engine traceLog last value equals: 'Annulation : Renommage : Nom → Identifiant'.
]

{ #category : 'tests - annulation' }
AXPLReflexivityEngineTest >> testIntercessionsSansEffetNeSontPasAnnulables [
    "What changes nothing has nothing to undo (and leaves nothing to revert in place
    of a real modification)."
    engine relabelDescription: 'ChampInexistant' to: 'Nouveau'.
    engine relabelDescription: 'Nom' to: 'Nom'.
    engine removeField: 'ChampInexistant'.
    engine setLevel: #base ofDescription: 'ChampInexistant'.
    engine updateExplanation: 'ChampInexistant' with: 'texte'.
    self should: [ engine relabelDescription: 'Nom' to: 'Prénom' ] raise: Error.
    self deny: engine canUndo.
]
