"
Test double for the #acceptAXPLVisitor: protocol. Each visitXxx: returns a
distinct symbol, which checks both the right dispatch AND that the visitor's
return value is propagated, which is precisely what SimpleRene's native
acceptSimpleReneVisitor: (without ^) does not do.
"
Class {
	#name : 'AXPLVisitorProbe',
	#superclass : 'Object',
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'visiting' }
AXPLVisitorProbe >> visitBooleanDescription: aDescription [
	^ #booleanVisited
]

{ #category : 'visiting' }
AXPLVisitorProbe >> visitDateDescription: aDescription [
	^ #dateVisited
]

{ #category : 'visiting' }
AXPLVisitorProbe >> visitDescription: aDescription [
	^ #genericVisited
]

{ #category : 'visiting' }
AXPLVisitorProbe >> visitNumberDescription: aDescription [
	^ #numberVisited
]

{ #category : 'visiting' }
AXPLVisitorProbe >> visitPriorityContainer: aContainer [
	^ #priorityContainerVisited
]

{ #category : 'visiting' }
AXPLVisitorProbe >> visitSingleOptionDescription: aDescription [
	^ #singleOptionVisited
]

{ #category : 'visiting' }
AXPLVisitorProbe >> visitStringDescription: aDescription [
	^ #stringVisited
]

{ #category : 'visiting' }
AXPLVisitorProbe >> visitPasswordDescription: aDescription [
	^ #passwordVisited
]
