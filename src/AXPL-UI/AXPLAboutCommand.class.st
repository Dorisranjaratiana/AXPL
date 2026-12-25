"
What AXΨL is.
"
Class {
	#name : 'AXPLAboutCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLAboutCommand class >> defaultIconName [
	^ #smallInfo
]

{ #category : 'testing' }
AXPLAboutCommand >> canBeExecuted [
	^ self app notNil
]

{ #category : 'executing' }
AXPLAboutCommand >> execute [
	self app openAbout
]

{ #category : 'initialization' }
AXPLAboutCommand >> initialize [
	super initialize.
	self
		name: 'À propos d''AXΨL';
		description: 'Ce qu''est le framework AXΨL.'
]
