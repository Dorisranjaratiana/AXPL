"
Trial of reusing Spec-Form (pharo-spec/Spec-Form) to draw the AXΨL forms:
Spec-Form loads with Pharo 13 and the SimpleRene version pinned by AXΨL, and
respects the level ①, explainability ②, Ψ fields and SimpleRene validation. No
window is opened.
"
Class {
	#name : 'AXPLSpecFormTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'framework'
	],
	#category : 'AXPL-SpecForm-Tests',
	#package : 'AXPL-SpecForm-Tests'
}

{ #category : 'running' }
AXPLSpecFormTest >> setUp [
	super setUp.
	client := ClientHopital new.
	framework := AXPLFramework for: client
]

{ #category : 'private' }
AXPLSpecFormTest >> widgetsOf: aPresenter [
	"The grid alternates label (SpLabelPresenter) and widget."
	^ (self cellsOf: aPresenter) reject: [ :each | each isKindOf: SpLabelPresenter ]
]

{ #category : 'helpers' }
AXPLSpecFormTest >> cellsOf: aPresenter [
	"The cells of the grid, without the boxes that vertically centre a label or a
	check box."
	^ aPresenter layout presenters collect: [ :each |
		(each class = SpPresenter and: [ each layout presenters size = 1 ])
			ifTrue: [ each layout presenters first ]
			ifFalse: [ each ] ]
]

{ #category : 'tests' }
AXPLSpecFormTest >> testUnLabelEtUnWidgetParChampVisible [
	AXPLFormBuilder levels do: [ :lvl |
		| presenter |
		presenter := framework specFormPresenterAt: lvl.
		self
			assert: presenter layout presenters size
			equals: 2 * (framework visibleFieldsAt: lvl) size ]
]

{ #category : 'tests' }
AXPLSpecFormTest >> testLesLabelsMarquentLesChampsRequis [
	| labels |
	labels := ((self cellsOf: (framework specFormPresenterAt: #simple))
		select: [ :each | each isKindOf: SpLabelPresenter ])
			collect: [ :each | each label ].
	self assert: (labels includes: 'Nom *').
	self assert: (labels includes: 'Urgent').
]

{ #category : 'tests' }
AXPLSpecFormTest >> testLAideEstLExplicationDuNiveau [
	"② Spec-Form alone would display SimpleRene's #comment (empty here)."
	| nom |
	nom := framework psiEngine readDescription: 'Nom'.
	#( #simple #expert ) do: [ :lvl |
		| widgets |
		widgets := self widgetsOf: (framework specFormPresenterAt: lvl).
		self assert: (widgets anySatisfy: [ :w | w help = (nom commentFor: lvl) ]) ]
]

{ #category : 'tests' }
AXPLSpecFormTest >> testLeChampDateEstAffiche [
	"Spec-Form has no visitDateDescription:: without AXPLSpecFormBuilder, « Date
	d'Admission » disappeared from the form."
	self assert: ((self widgetsOf: (framework specFormPresenterAt: #base))
		anySatisfy: [ :w | w isKindOf: SpDatePresenter ]).
]

{ #category : 'tests' }
AXPLSpecFormTest >> testUnChampCreeParPsiApparait [
	| avant |
	avant := (framework specFormPresenterAt: #simple) layout presenters size.
	framework psiEngine
		createField: 'Note interne'
		type: SRStringDescription
		level: #simple
		explanation: 'Remarque libre.'.
	self assert: (framework specFormPresenterAt: #simple) layout presenters size equals: avant + 2.
]

{ #category : 'tests' }
AXPLSpecFormTest >> testChaqueSaisieEstValideeAvantDEtreEcrite [
	"A value refused by SimpleRene is not written: the field's tooltip says so and
	the application is notified; a correct value is written at once and the
	explanation returns."
	| refus presenter ageInput age |
	refus := Dictionary new.
	presenter := AXPLSpecFormPresenter
		on: framework
		level: #simple
		owner: nil
		validationHandler: [ :desc :message | refus at: desc label put: message ].
	age := framework psiEngine readDescription: 'Âge'.
	ageInput := presenter widgetFor: 'Âge'.
	ageInput number: -5.
	self assert: client age equals: 0.
	self assert: (refus at: 'Âge') notNil.
	self assert: (ageInput help beginsWith: '⚠').
	ageInput number: 30.
	self assert: client age equals: 30.
	self assert: (refus at: 'Âge') isNil.
	self assert: ageInput help equals: (age commentFor: #simple).
]

{ #category : 'tests' }
AXPLSpecFormTest >> testSaveVerifieToutLeFormulaire [
	| presenter |
	"A negative age written outside the form (bePositive) is detected."
	client nom: 'Ranjaratiana'; prenom: 'Doris'; age: -5.
	presenter := framework specFormPresenterAt: #simple.
	self assert: presenter save notNil.
	client age: 30.
	self assert: presenter save isNil.
]

{ #category : 'tests' }
AXPLSpecFormTest >> testLaFenetreSOuvreAChaqueNiveau [
	"Regression, observed in a real image: Spec-Form's newDropDown has no Morphic
	adapter (« No binding for DropDownAdapter found »). The other tests only
	build the presenters; this one really opens the window."
	AXPLFormBuilder levels do: [ :lvl |
		| window |
		window := (framework specFormPresenterAt: lvl) open.
		window close ]
]

{ #category : 'tests' }
AXPLSpecFormTest >> testLeChampAChoixGardeSaValeur [
	| sexe dropList |
	sexe := framework psiEngine readDescription: 'Sexe'.
	sexe write: 'Féminin' to: client.
	dropList := (self widgetsOf: (framework specFormPresenterAt: #simple))
		detect: [ :w | w isKindOf: SpDropListPresenter ].
	self assert: dropList selectedItem equals: 'Féminin'.
]

{ #category : 'tests' }
AXPLSpecFormTest >> testLeLabelPorteLExplicationDuNiveau [
	"Regression, observed in a real image: with Spec-Form's String labels, no more
	explanation tooltip on hover."
	| nom |
	nom := framework psiEngine readDescription: 'Nom'.
	#( #simple #expert ) do: [ :lvl |
		self
			assert: ((framework specFormPresenterAt: lvl) labelFor: 'Nom') help
			equals: (nom commentFor: lvl) ]
]

{ #category : 'tests' }
AXPLSpecFormTest >> testLeLabelSignaleUneSaisieRefusee [
	| presenter age |
	presenter := framework specFormPresenterAt: #simple.
	age := framework psiEngine readDescription: 'Âge'.
	(presenter widgetFor: 'Âge') number: -5.
	self assert: ((presenter labelFor: 'Âge') help beginsWith: '⚠').
	(presenter widgetFor: 'Âge') number: 30.
	self assert: (presenter labelFor: 'Âge') help equals: (age commentFor: #simple).
	self assert: (presenter labelFor: 'Âge') label equals: 'Âge *'.
]
