"
Spec-Form form builder (pharo-spec/Spec-Form, E. Lorenzano) adapted to AXΨL.
Spec-Form draws the label / widget grid from the SimpleRene descriptions; AXΨL
only adds what is its own:
- ② the help of each field is the explanation of the current LEVEL
  (commentFor:), not SimpleRene's single #comment;
- required fields are marked with a star;
- two types that Spec-Form does not display yet: Date (it has no
  visitDateDescription:, the field disappeared) and password (shown in clear,
  like ordinary text);
- a nil text does not crash the text field;
- the choice field uses newDropList: Spec-Form's newDropDown
  (SpDropDownPresenter) has no Morphic adapter in Pharo 13
  (""No binding for DropDownAdapter found"" when the window opens).
Each input is validated by SimpleRene before being written
(write:description:): a refused value is not written, the field's tooltip shows
⚠ and the message, and the presenter notifies the application.
The level filtering ① is done beforehand (AXPLSpecFormPresenter only gives it
the visible fields).
"
Class {
	#name : 'AXPLSpecFormBuilder',
	#superclass : 'SFGridPresenterBuilder',
	#instVars : [
		'level',
		'widgets',
		'labels'
	],
	#category : 'AXPL-SpecForm',
	#package : 'AXPL-SpecForm'
}

{ #category : 'private' }
AXPLSpecFormBuilder >> appendWidget: aWidget description: aDescription [
	"The label is a real presenter (and not the String that Spec-Form puts in its
	grid): it carries the tooltip ② (or ⚠), as in the original AXΨL window.
	Hovering the input field, Morphic did not show the tooltip (observed in a
	real image).
	SpDatePresenter (composite) has no tooltip: help: raises doesNotUnderstand
	on it (checked by the CI)."
	| label |
	label := presenter newLabel label: (self labelTextFor: aDescription).
	self labels at: aDescription put: label.
	self widgets at: aDescription put: aWidget.
	self markDescription: aDescription with: nil.
	"The name and the check box are vertically centred on their row, in a small
	box: placed at the top of the row (the grid's default), the name was higher
	than its field, and the ""Urgent"" check box seemed shifted below its name;
	it was hard to see (observed on a real window). The other fields keep the
	whole height of their cell. (Centring through the grid constraints made all
	rows taller.)"
	builder
		add: (self labelCell: label);
		add: ((aWidget isKindOf: SpCheckBoxPresenter)
			ifTrue: [ self centeredVertically: aWidget ]
			ifFalse: [ aWidget ]);
		nextRow
]

{ #category : 'accessing' }
AXPLSpecFormBuilder >> labelFor: aLabel [
	"The label (presenter) of the field with this label, or nil."
	^ self labels keys
		detect: [ :each | each label = aLabel ]
		ifFound: [ :description | self labels at: description ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
AXPLSpecFormBuilder >> labels [
	"description → label (SpLabelPresenter)"
	^ labels ifNil: [ labels := IdentityDictionary new ]
]

{ #category : 'private' }
AXPLSpecFormBuilder >> markDescription: aDescription with: aMessageOrNil [
	"The explanation (or the refusal) on the label AND on the input field."
	(self labels at: aDescription ifAbsent: [ nil ]) ifNotNil: [ :label |
		self mark: label for: aDescription with: aMessageOrNil ].
	(self widgets at: aDescription ifAbsent: [ nil ]) ifNotNil: [ :widget |
		self mark: widget for: aDescription with: aMessageOrNil ]
]

{ #category : 'private' }
AXPLSpecFormBuilder >> labelTextFor: aDescription [
	^ aDescription isRequired
		ifTrue: [ aDescription label , ' *' ]
		ifFalse: [ aDescription label ]
]

{ #category : 'accessing' }
AXPLSpecFormBuilder >> level [
	^ level
]

{ #category : 'accessing' }
AXPLSpecFormBuilder >> level: aLevel [
	level := aLevel
]

{ #category : 'private' }
AXPLSpecFormBuilder >> textRowFor: aDescription password: isPassword [
	| textInput |
	textInput := self newTextInput.
	isPassword ifTrue: [ textInput bePassword ].
	textInput
		text: ((self read: aDescription) ifNil: [ '' ] ifNotNil: [ :value | value asString ]);
		editable: aDescription isReadOnly not;
		whenTextChangedDo: [ :aString | self write: aString description: aDescription ].
	self appendWidget: textInput description: aDescription
]

{ #category : 'visiting' }
AXPLSpecFormBuilder >> visitDateDescription: aDescription [
	| input |
	input := self instantiate: SpDatePresenter.
	input date: ((self read: aDescription) ifNil: [ Date today ]).
	input whenDateChanged: [ :aDate | self write: aDate description: aDescription ].
	self appendWidget: input description: aDescription
]

{ #category : 'visiting' }
AXPLSpecFormBuilder >> visitPasswordDescription: aDescription [
	self textRowFor: aDescription password: true
]

{ #category : 'visiting' }
AXPLSpecFormBuilder >> visitStringDescription: aDescription [
	self textRowFor: aDescription password: false
]

{ #category : 'visiting' }
AXPLSpecFormBuilder >> visitSingleOptionDescription: aDescription [
	"newDropList of the SpTPresenterBuilder trait goes through #application, which
	this builder does not have: we ask the form's presenter.
	Fixed: the list was always created ""without selection""
	(startWithoutSelection). When Spec builds its widget, it then clears the
	selection (SpMorphicDropListAdapter >> verifyInitialStatus); the list
	signalled this change and nil was written into the object. The choice was
	lost at each redraw of the form (opening a record, changing level or
	context), then saved empty in the STON. ""Without selection"" is therefore
	only asked for when the field has no value, and an empty selection is never
	written (the list offers no empty choice)."
	| dropList value |
	value := self read: aDescription.
	dropList := self presenter newDropList.
	value ifNil: [ dropList startWithoutSelection ].
	dropList
		items: aDescription options;
		display: [ :each |
			each
				ifNil: [ '' ]
				ifNotNil: [ aDescription reference toString: each ] ].
	value ifNotNil: [ dropList selectItem: value ].
	dropList
		enabled: aDescription isReadOnly not;
		whenSelectedItemChangedDo: [ :each |
			each ifNotNil: [ self write: each description: aDescription ] ].
	self appendWidget: dropList description: aDescription
]

{ #category : 'private' }
AXPLSpecFormBuilder >> mark: aWidget for: aDescription with: aMessageOrNil [
	"② The tooltip gives the explanation of the level; as long as an input is
	refused, it gives SimpleRene's message."
	(aWidget respondsTo: #help:) ifFalse: [ ^ self ].
	aWidget help: (aMessageOrNil
		ifNil: [ aDescription commentFor: level ]
		ifNotNil: [ '⚠ ' , aMessageOrNil asString ])
]

{ #category : 'visiting' }
AXPLSpecFormBuilder >> visitBooleanDescription: aDescription [
	"Like Spec-Form, but a nil value is an unchecked box."
	| checkbox |
	checkbox := self newCheckBox
		state: (self read: aDescription) == true;
		enabled: aDescription isReadOnly not;
		whenChangedDo: [ :aValue | self write: aValue description: aDescription ];
		yourself.
	self appendWidget: checkbox description: aDescription
]

{ #category : 'visiting' }
AXPLSpecFormBuilder >> visitContainer: aContainer [
	"10 pixels between rows: with 30-pixel input fields, one row every 40 pixels,
	on which AXPLFormApp computes the window height."
	super visitContainer: aContainer.
	gridLayout
		rowSpacing: 10;
		columnSpacing: 15
]

{ #category : 'accessing' }
AXPLSpecFormBuilder >> widgetFor: aLabel [
	^ self widgets keys
		detect: [ :each | each label = aLabel ]
		ifFound: [ :description | self widgets at: description ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
AXPLSpecFormBuilder >> widgets [
	"description → input widget"
	^ widgets ifNil: [ widgets := IdentityDictionary new ]
]

{ #category : 'private' }
AXPLSpecFormBuilder >> write: anObject description: aDescription [
	"Validated before being written (SimpleRene rules: required, type,
	conditions); a refused value is not written."
	| message |
	message := aDescription validationMessageFor: anObject.
	message ifNil: [ super write: anObject description: aDescription ].
	self markDescription: aDescription with: message.
	presenter notifyValidationOf: aDescription message: message.
	^ message
]

{ #category : 'private' }
AXPLSpecFormBuilder >> centeredVertically: aPresenter [
	"A box that centres aPresenter vertically, aligned left."
	^ presenter newPresenter
		layout: (SpBoxLayout newLeftToRight
			vAlignCenter;
			add: aPresenter expand: false;
			yourself);
		yourself
]

{ #category : 'private' }
AXPLSpecFormBuilder >> labelCell: aLabel [
	"The column of names: 150 pixels, the name vertically centred on its input
	field."
	^ presenter newPresenter
		layout: (SpBoxLayout newLeftToRight
			vAlignCenter;
			add: aLabel width: 150;
			yourself);
		yourself
]
