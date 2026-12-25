"
Example context for AXPLContextTest: it proves that a context is added by a
simple subclass of AXPLContext, without touching the framework.
"
Class {
	#name : 'AXPLContextDatesOnly',
	#superclass : 'AXPLContext',
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'testing' }
AXPLContextDatesOnly >> accepts: aDescription [
	^ aDescription isKindOf: SRDateDescription
]

{ #category : 'accessing' }
AXPLContextDatesOnly >> label [
	^ 'Dates seulement'
]

{ #category : 'explaining' }
AXPLContextDatesOnly >> reasonForHiding: aDescription [
	^ 'ce n''est pas une date'
]
