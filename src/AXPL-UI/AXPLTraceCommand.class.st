"
Ψ: timestamped history of the intercessions.
"
Class {
	#name : 'AXPLTraceCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLTraceCommand class >> defaultIconName [
	^ #smallInfo
]

{ #category : 'accessing' }
AXPLTraceCommand class >> defaultShortcutKey [
	"Ctrl+Shift+T (Cmd+Shift+T on Mac)"
	^ $t meta shift
]

{ #category : 'testing' }
AXPLTraceCommand >> canBeExecuted [
	^ self isPsiAvailable
]

{ #category : 'executing' }
AXPLTraceCommand >> execute [
	self app showTrace
]

{ #category : 'initialization' }
AXPLTraceCommand >> initialize [
	super initialize.
	self
		name: 'Trace Ψ…';
		description: 'Ψ : historique horodaté des intercessions.'
]

{ #category : 'testing' }
AXPLTraceCommand class >> isPsi [
	^ true
]
