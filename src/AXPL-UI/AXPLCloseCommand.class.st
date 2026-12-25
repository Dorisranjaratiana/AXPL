"
Close the AXΨL window.
"
Class {
	#name : 'AXPLCloseCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLCloseCommand class >> defaultIconName [
	^ #smallCancel
]

{ #category : 'testing' }
AXPLCloseCommand >> canBeExecuted [
	^ self app notNil
]

{ #category : 'executing' }
AXPLCloseCommand >> execute [
	self app window ifNotNil: [ :window | window close ]
]

{ #category : 'initialization' }
AXPLCloseCommand >> initialize [
	super initialize.
	self
		name: 'Fermer';
		description: 'Fermer la fenêtre.'
]
