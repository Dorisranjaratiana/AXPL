"
""Spec2 visitor (concrete implementation of AXPLVisitor) that generates the
desktop UI widgets from the descriptions.
Implements relations ⑦ (Meta → L) and ⑧ (L → User).
Each visitXxx: generates the appropriate widget with label, tooltip (②) and
binding. assembleContainer: stacks the built widgets in a vertical SpBoxLayout.
withLabel:for: assembles label + widget in a horizontal row.
Always works on the shared metaContainer through the filtered descriptions.
Construction: (AXPLSpecVisitor on: anObject level: aLevel) presenter: aSpPresenter.
The level is given to it (as to AXPLJsonVisitor); presenter only serves the
Spec2 widget factories (newLabel, newTextInput...): any SpPresenter is fine,
not only the AXPLFormApp window.""
"
Class {
	#name : 'AXPLSpecVisitor',
	#superclass : 'AXPLVisitor',
	#instVars : [
		'presenter'
	],
	#category : 'AXPL-UI',
	#package : 'AXPL-UI'
}

{ #category : 'building' }
AXPLSpecVisitor >> assembleContainer: aCollectionOfItems [
    | mainLayout |
    mainLayout := SpBoxLayout newVertical spacing: 8.
    aCollectionOfItems do: [ :item | mainLayout add: item expand: false ].
    ^ mainLayout
]

{ #category : 'private' }
AXPLSpecVisitor >> labelTextFor: aDescription [
	"Visually marks required fields (beRequired), so that the user knows before
	validating why Save may fail."
	^ aDescription isRequired
		ifTrue: [ aDescription label , ' *' ]
		ifFalse: [ aDescription label ]
]

{ #category : 'accessing' }
AXPLSpecVisitor >> presenter: aPresenter [
	presenter := aPresenter
]

{ #category : 'visiting' }
AXPLSpecVisitor >> visitBooleanDescription: aDesc [
    | checkbox currentLevel explicabilityText |
    
    currentLevel := level.
    explicabilityText := aDesc commentFor: currentLevel.

    checkbox := presenter newCheckBox.
    checkbox label: (self labelTextFor: aDesc).
    "FIX: we pass the extracted String, not the dictionary"
    checkbox help: (explicabilityText isString ifTrue: [ explicabilityText ] ifFalse: [ '' ]).
    
    checkbox state: (aDesc read: targetObject).
    checkbox whenActivatedDo: [
        self mark: checkbox for: aDesc with: (self commit: true for: aDesc) ].
    checkbox whenDeactivatedDo: [
        self mark: checkbox for: aDesc with: (self commit: false for: aDesc) ].

    ^ checkbox
]

{ #category : 'visiting' }
AXPLSpecVisitor >> visitDateDescription: aDescription [
    | input dateValue currentLevel explicabilityText label |
    
    currentLevel := level.
    explicabilityText := aDescription commentFor: currentLevel.

    input := SpDatePresenter new.
    dateValue := aDescription read: targetObject.
    input date: (dateValue ifNil: [ Date today ] ifNotNil: [ dateValue ]).
    label := presenter newLabel label: (self labelTextFor: aDescription).
    label help: (explicabilityText isString ifTrue: [ explicabilityText ] ifFalse: [ '' ]).
    input whenDateChanged: [ :aDate |
        self mark: label for: aDescription with: (self commit: aDate for: aDescription) ].

    ^ self withLabel: label for: input
]

{ #category : 'visiting' }
AXPLSpecVisitor >> visitNumberDescription: aDescription [
    | input numValue currentLevel explicabilityText label |
    
    currentLevel := level.
    explicabilityText := aDescription commentFor: currentLevel.

    input := presenter newNumberInput.
    numValue := aDescription read: targetObject.
    input number: (numValue ifNil: [ 0 ]).

    label := presenter newLabel label: (self labelTextFor: aDescription).
    label help: (explicabilityText isString ifTrue: [ explicabilityText ] ifFalse: [ '' ]).
    input whenNumberChangedDo: [ :num |
        self mark: label for: aDescription with: (self commit: num for: aDescription) ].

    ^ self withLabel: label for: input
]

{ #category : 'visiting' }
AXPLSpecVisitor >> visitSingleOptionDescription: aDesc [
    | drop row label currentLevel explicabilityText |

    currentLevel := level.
    explicabilityText := aDesc commentFor: currentLevel.

    label := presenter newLabel label: (self labelTextFor: aDesc).
    label help: (explicabilityText isString ifTrue: [ explicabilityText ] ifFalse: [ '' ]).

    drop := presenter newDropList.
    drop items: aDesc options.
    drop selectItem: (aDesc read: targetObject).
    drop whenSelectedItemChangedDo: [ :item |
        self mark: label for: aDesc with: (self commit: item for: aDesc) ].

    row := SpBoxLayout newHorizontal spacing: 15.
    row add: label width: 140.
    row add: drop expand: true.
    ^ row
]

{ #category : 'visiting' }
AXPLSpecVisitor >> visitPasswordDescription: aDesc [
    ^ self textRowFor: aDesc password: true
]

{ #category : 'visiting' }
AXPLSpecVisitor >> visitStringDescription: aDesc [
    ^ self textRowFor: aDesc password: false
]

{ #category : 'private' }
AXPLSpecVisitor >> textRowFor: aDesc password: isPassword [
    | input row label currentLevel explicabilityText value |

    currentLevel := level.
    explicabilityText := aDesc commentFor: currentLevel.

    label := presenter newLabel label: (self labelTextFor: aDesc).
    label help: (explicabilityText isString ifTrue: [ explicabilityText ] ifFalse: [ '' ]).

    input := presenter newTextInput.
    isPassword ifTrue: [ input bePassword ].
    value := aDesc read: targetObject.
    input text: (value ifNil: [ '' ] ifNotNil: [ value asString ]).
    input whenTextChangedDo: [ :txt |
        self mark: label for: aDesc with: (self commit: txt for: aDesc) ].

    row := SpBoxLayout newHorizontal spacing: 15.
    row add: label width: 140.
    row add: input expand: true.
    ^ row
]

{ #category : 'label' }
AXPLSpecVisitor >> withLabel: aLabel for: aWidget [
    "If aLabel is already a Presenter (object), it is added directly. If it is a
     String, a new label is created."
    | row labelPresenter |
    
    labelPresenter := (aLabel isString) 
        ifTrue: [ presenter newLabel label: aLabel ] 
        ifFalse: [ aLabel ]. "We keep the label object with its .help"

    row := SpBoxLayout newHorizontal spacing: 15.
    row add: labelPresenter width: 140.
    row add: aWidget expand: true.
    ^ row
]

{ #category : 'private' }
AXPLSpecVisitor >> mark: aLabelledPresenter for: aDescription with: messageOrNil [
    "Reports a refused input on the field itself through its tooltip: SimpleRene's
    message replaces the explanation ② as long as the input is refused. The TEXT
    of the label never changes: a LabelMorph whose content is changed after
    display resizes to its text (fitContents) and loses its fixed width of 140;
    the field slid under the label column. Observed on a real image."
    | explanation |
    explanation := aDescription commentFor: level.
    aLabelledPresenter help: (messageOrNil
        ifNil: [ explanation isString ifTrue: [ explanation ] ifFalse: [ '' ] ]
        ifNotNil: [ '⚠ ' , messageOrNil asString ])
]
