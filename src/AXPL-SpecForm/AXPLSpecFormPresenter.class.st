"
AXΨL form drawn by Spec-Form: an SFContainerPresenter of Spec-Form
(pharo-spec/Spec-Form, E. Lorenzano), fed by AXΨL. It draws the form of the
AXPLFormApp window.
- ① it only receives the fields visible at the requested level
  (AXPLFramework >> visibleFieldsAt:), including those created by Ψ;
- ② each field shows the explanation of this level (AXPLSpecFormBuilder);
- input goes through a direct SimpleRene memento (SRStraightMemento): each
  value is validated by SimpleRene's rules, then written immediately into the
  object; a refused value is not written, the field says so (⚠ in its tooltip)
  and validationHandler is notified (like AXPLVisitor >> commit:for:).

	((AXPLFramework for: ClientHopital new) specFormPresenterAt: #base) open.
"
Class {
	#name : 'AXPLSpecFormPresenter',
	#superclass : 'SFContainerPresenter',
	#instVars : [
		'level',
		'validationHandler',
		'builder'
	],
	#category : 'AXPL-SpecForm',
	#package : 'AXPL-SpecForm'
}

{ #category : 'private' }
AXPLSpecFormPresenter class >> defaultPresenterBuilder [
	^ AXPLSpecFormBuilder
]

{ #category : 'instance creation' }
AXPLSpecFormPresenter class >> on: anAXPLFramework level: aLevel [
	^ self on: anAXPLFramework level: aLevel owner: nil validationHandler: nil
]

{ #category : 'instance creation' }
AXPLSpecFormPresenter class >> on: anAXPLFramework level: aLevel owner: aPresenterOrNil validationHandler: aBlockOrNil [
	"aBlockOrNil: [ :description :messageOrNil | ... ], called after each input
	(SimpleRene's message if it is refused, nil otherwise)."
	^ self
		on: anAXPLFramework
		level: aLevel
		fields: (anAXPLFramework visibleFieldsAt: aLevel)
		owner: aPresenterOrNil
		validationHandler: aBlockOrNil
]

{ #category : 'instance creation' }
AXPLSpecFormPresenter class >> on: anAXPLFramework level: aLevel fields: aCollectionOfDescriptions owner: aPresenterOrNil validationHandler: aBlockOrNil [
	"aCollectionOfDescriptions: the fields to show (chosen by a context, see
	AXPLFramework >> visibleFieldsIn:); aLevel: the level whose explanations ②
	are shown."
	| container memento form |
	container := SRPriorityContainer new.
	container label: anAXPLFramework metaContainer label.
	container initialExtent: 520 @ 640.
	aCollectionOfDescriptions do: [ :each | container add: each ].
	memento := SRStraightMemento
		model: anAXPLFramework targetObject
		description: container.
	form := self basicNew.
	aPresenterOrNil ifNotNil: [ form owner: aPresenterOrNil ].
	^ form
		setLevel: aLevel validationHandler: aBlockOrNil;
		initializeMemento: memento description: container parent: nil;
		yourself
]

{ #category : 'building' }
AXPLSpecFormPresenter >> build [
	builder := self presenterBuilderClass new
		presenter: self;
		level: level;
		yourself.
	builder visit: self description
]

{ #category : 'accessing' }
AXPLSpecFormPresenter >> level [
	^ level
]

{ #category : 'private' }
AXPLSpecFormPresenter >> notifyValidationOf: aDescription message: aMessageOrNil [
	validationHandler ifNotNil: [ :handler |
		handler value: aDescription value: aMessageOrNil ]
]

{ #category : 'actions' }
AXPLSpecFormPresenter >> save [
	"Checks the whole form with SimpleRene's rules (the values are already in the
	object). Returns nil, or the error message."
	[ self memento validate ]
		on: SRValidationError
		do: [ :error | ^ error messageText ].
	^ nil
]

{ #category : 'private' }
AXPLSpecFormPresenter >> setLevel: aLevel validationHandler: aBlockOrNil [
	level := aLevel.
	validationHandler := aBlockOrNil
]

{ #category : 'accessing' }
AXPLSpecFormPresenter >> labelFor: aLabel [
	"The label (with its tooltip ②) of the field with this label, or nil."
	^ builder labelFor: aLabel
]

{ #category : 'accessing' }
AXPLSpecFormPresenter >> widgetFor: aLabel [
	"The input widget of the field with this label (nil if it is not displayed)."
	^ builder widgetFor: aLabel
]
