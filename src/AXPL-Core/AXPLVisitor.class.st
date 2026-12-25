"
""Abstract generation contract (⑦): independent of any UI toolkit.
AXPLSpecVisitor (Spec2, desktop) is its only concrete implementation today,
but a future web visitor (Seaside, JSON export for a separate frontend, etc.)
only has to inherit from here, without depending on Spec2 or AXPL-UI, to
replay exactly the same adaptation (①), the same graded explainability (②)
and the same reflexivity (Ψ) on a different target.

visit: and visitPriorityContainer: walk the meta-model generically and
delegate to acceptAXPLVisitor: for the double dispatch; only building a widget
per field type (visitXxxDescription:) and assembling a container
(assembleContainer:) are left to each concrete subclass.""
"
Class {
	#name : 'AXPLVisitor',
	#superclass : 'Object',
	#instVars : [
		'targetObject',
		'level',
		'validationHandler'
	],
	#category : 'AXPL-Core',
	#package : 'AXPL-Core'
}

{ #category : 'instance creation' }
AXPLVisitor class >> on: aTargetObject level: aLevel [
	"Construction contract shared by all concrete visitors: the business object to
	read/write, and the current level (which chooses the explanation ② to
	display). A visitor never fetches this level from a window or a request:
	it is given to it."
	^ self new
		targetObject: aTargetObject;
		level: aLevel;
		yourself
]

{ #category : 'accessing' }
AXPLVisitor >> level [
	^ level
]

{ #category : 'accessing' }
AXPLVisitor >> level: aSymbol [
	level := aSymbol
]

{ #category : 'building' }
AXPLVisitor >> assembleContainer: aCollectionOfItems [
	"Assembles the elements already built (one per visible field) into a container
	suited to the target: SpBoxLayout for Spec2, an HTML tag for the web, an
	Array for a JSON export, etc."
	^ self subclassResponsibility
]

{ #category : 'accessing' }
AXPLVisitor >> targetObject [
	^ targetObject
]

{ #category : 'accessing' }
AXPLVisitor >> targetObject: anObject [
	"This method lets any object be injected from outside"
	targetObject := anObject
]

{ #category : 'visiting' }
AXPLVisitor >> visit: aCollection [
	| items |
	items := aCollection collect: [ :desc | desc acceptAXPLVisitor: self ].
	^ self assembleContainer: items
]

{ #category : 'visiting' }
AXPLVisitor >> visitBooleanDescription: aDescription [
	^ self subclassResponsibility
]

{ #category : 'visiting' }
AXPLVisitor >> visitDateDescription: aDescription [
	^ self subclassResponsibility
]

{ #category : 'visiting' }
AXPLVisitor >> visitDescription: aDescription [
	"Reached for any SimpleRene type that AXPL cannot render (Time, DateAndTime,
	MultipleOption, relations, files...). It used to fall back to a text field:
	the input was then refused by the type check, or written with the wrong
	type, without any message. A framework must clearly refuse what it does not
	handle."
	^ Error signal: 'Type de description non supporté par AXPL : ' ,
		aDescription class name , ' (champ "' , aDescription label asString ,
		'"). Types supportés : String, Number, Boolean, Date, SingleOption, Password.'
]

{ #category : 'visiting' }
AXPLVisitor >> visitPasswordDescription: aDescription [
	^ self subclassResponsibility
]

{ #category : 'visiting' }
AXPLVisitor >> visitNumberDescription: aDescription [
	^ self subclassResponsibility
]

{ #category : 'visiting' }
AXPLVisitor >> visitPriorityContainer: aContainer [
	^ self visit: aContainer children
]

{ #category : 'visiting' }
AXPLVisitor >> visitSingleOptionDescription: aDescription [
	^ self subclassResponsibility
]

{ #category : 'visiting' }
AXPLVisitor >> visitStringDescription: aDescription [
	^ self subclassResponsibility
]

{ #category : 'writing' }
AXPLVisitor >> commit: aValue for: aDescription [
	"The single path of any input to the business object, whatever the field type:
	only what the description's rules accept is written, and there is always a
	notification (validationHandler), with an error message or nil, so that the
	interface can display it. Before, only text and number were validated, and
	a refusal was silent: the screen showed a value the object did not have."
	| message |
	message := aDescription validationMessageFor: aValue.
	message ifNil: [ aDescription write: aValue to: targetObject ].
	self validationHandler value: aDescription value: message.
	^ message
]

{ #category : 'accessing' }
AXPLVisitor >> validationHandler [
	^ validationHandler ifNil: [ [ :description :messageOrNil | ] ]
]

{ #category : 'accessing' }
AXPLVisitor >> whenValidationChangedDo: aBlock [
	"aBlock receives the description and the error message (nil if the input is
	valid and was written)."
	validationHandler := aBlock
]
