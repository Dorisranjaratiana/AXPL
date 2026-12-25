"
Tests of AXPLSpecVisitor (⑦ desktop) without opening a window: the Spec2
widgets are built by any SpPresenter, then inspected. Checks what the user sees
(label, star of required fields, help ② according to the level, masking of
passwords) and above all that the input actually reaches the business object, a
binding never tested until then.
"
Class {
	#name : 'AXPLSpecVisitorTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'container',
		'presenter'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLSpecVisitorTest >> setUp [
    super setUp.
    client := ClientHopital new.
    container := client class descriptionForAXPL.
    presenter := SpPresenter new.
]

{ #category : 'private' }
AXPLSpecVisitorTest >> descriptionLabelled: aLabel [
    ^ container children detect: [ :d | d label = aLabel ]
]

{ #category : 'private' }
AXPLSpecVisitorTest >> visitorAt: aLevel [
    ^ (AXPLSpecVisitor on: client level: aLevel)
        presenter: presenter;
        yourself
]

{ #category : 'tests' }
AXPLSpecVisitorTest >> testSaisieTexteEcriteDansLObjetMetier [
    | row input |
    row := (self visitorAt: #simple) visitStringDescription: (self descriptionLabelled: 'Nom').
    input := row presenters last.
    input text: 'Ranjaratiana'.
    self assert: client nom equals: 'Ranjaratiana'.
]

{ #category : 'tests' }
AXPLSpecVisitorTest >> testCaseACocherEcriteDansLObjetMetier [
    | checkbox |
    checkbox := (self visitorAt: #simple) visitBooleanDescription: (self descriptionLabelled: 'Urgent').
    checkbox state: true.
    self assert: client isUrgent.
    checkbox state: false.
    self deny: client isUrgent.
]

{ #category : 'tests' }
AXPLSpecVisitorTest >> testChampRequisMarqueParUneEtoile [
    | row |
    row := (self visitorAt: #simple) visitStringDescription: (self descriptionLabelled: 'Nom').
    self assert: row presenters first label equals: 'Nom *'.
]

{ #category : 'tests' }
AXPLSpecVisitorTest >> testAideSuitLeNiveauDuVisiteur [
    "② The help displayed is that of the level given to the visitor, not that of
    some drop-down list."
    | desc helpSimple helpExpert |
    desc := self descriptionLabelled: 'Nom'.
    helpSimple := ((self visitorAt: #simple) visitStringDescription: desc) presenters first help.
    helpExpert := ((self visitorAt: #expert) visitStringDescription: desc) presenters first help.
    self assert: helpSimple equals: (desc commentFor: #simple).
    self assert: helpExpert equals: (desc commentFor: #expert).
    self deny: helpSimple equals: helpExpert.
]

{ #category : 'tests' }
AXPLSpecVisitorTest >> testMotDePasseMasque [
    | desc row |
    desc := SRPasswordDescription new label: 'Mot de passe'; accessor: #nom; yourself.
    row := (self visitorAt: #simple) visitPasswordDescription: desc.
    self assert: row presenters last isPassword.
]

{ #category : 'tests' }
AXPLSpecVisitorTest >> testUnElementParChampVisible [
    | visible layout |
    visible := (AXPLFramework for: client) visibleFieldsAt: #base.
    layout := (self visitorAt: #base) visit: visible.
    self assert: layout presenters size equals: visible size.
]

{ #category : 'tests' }
AXPLSpecVisitorTest >> testSaisieRefuseeSignaleeSurLeChamp [
    "-5 in Âge: refused, reported by the field's tooltip, the object keeps its
    value; a corrected input restores the explanation."
    | desc row label input |
    desc := self descriptionLabelled: 'Âge'.
    client age: 30.
    row := (self visitorAt: #simple) visitNumberDescription: desc.
    label := row presenters first.
    input := row presenters last.
    input number: -5.
    self assert: client age equals: 30.
    self assert: label help equals: '⚠ ' , (desc validationMessageFor: -5) asString.
    input number: 33.
    self assert: client age equals: 33.
    self assert: label help equals: (desc commentFor: #simple).
    "Regression: the label text changed, and Morphic then made it lose its fixed
    width; the field shifted."
    self assert: label label equals: 'Âge *'.
]

{ #category : 'tests' }
AXPLSpecVisitorTest >> testChampCreeParPsiAfficheSonExplication [
    "② The field created by Ψ shows its help on hover, like the others, and its
    input goes into the object (#properties dictionary)."
    | engine desc row |
    engine := AXPLReflexivityEngine new metaContainer: container; yourself.
    desc := engine
        createField: 'Note interne'
        type: SRStringDescription
        level: #simple
        explanation: 'Remarque libre du soignant.'.
    row := (self visitorAt: #simple) visitStringDescription: desc.
    self assert: row presenters first help equals: 'Remarque libre du soignant.'.
    row presenters last text: 'RAS'.
    self assert: (desc read: client) equals: 'RAS'.
]
