Extension { #name : 'SRDescription' }

{ #category : '*AXPL-Descriptions' }
SRDescription >> acceptAXPLVisitor: aVisitor [
	"AXPL's own double-dispatch protocol: unlike #acceptSimpleReneVisitor:
	(native, without ^, meant for visitors with side effects), this one
	returns the visitor's result, which AXPLSpecVisitor needs to build and
	return a widget."

	^ aVisitor visitDescription: self
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> axplExplanation [
	"② The explainability decorator, or nil if none was ever set."

	^ self propertyAt: #axplExplanation ifAbsent: [ nil ]
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> axplExplanation: anExplanationOrNil [
	"nil removes the property (back to SimpleRene's #comment)."

	self propertyAt: #axplExplanation putRemovingNil: anExplanationOrNil
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> axplId [
	"② The field's fixed identifier, or nil if it has none yet: the Ψ engine
	sets one on every field (the accessor's selector for a declared field,
	the #properties key for a field created by Ψ). It never changes, even
	when the label does: modifications and their replay use it to find the
	field."

	^ self propertyAt: #axplId ifAbsent: [ nil ]
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> axplId: aSymbol [
	"Can also be set in descriptionForAXPL, to choose the identifier."

	self propertyAt: #axplId put: aSymbol asSymbol
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> commentFor: aLevel [
	"② Explainability (X): the text to show at this level. Search order: the
	AXPL explanation of the level, then the common AXPL explanation
	(AXPLExplanation, stored in the properties), then SimpleRene's #comment.
	A Dictionary #comment (old AXPL format) is still read, so as not to break
	an existing application."

	| raw |
	self axplExplanation ifNotNil: [ :explanation |
		(explanation textFor: aLevel) ifNotNil: [ :text | ^ text ] ].
	raw := self comment.
	raw ifNil: [ ^ '' ].
	raw isString ifTrue: [ ^ raw ].
	(raw isKindOf: Dictionary) ifTrue: [
		^ raw at: aLevel ifAbsent: [ raw at: #base ifAbsent: [ '' ] ] ].
	^ ''
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> explanation [
	"② The explainability decorator, created on first need (taking over any
	existing #comment, so that nothing is lost)."

	^ self
		propertyAt: #axplExplanation
		ifAbsentPut: [ AXPLExplanation fromLegacyComment: self comment ]
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> explanation: aStringOrDictionary [
	"② Declares the explanation: a String (the same at every level) or a
	Dictionary level → text. Never writes into #comment."

	self axplExplanation: ((aStringOrDictionary isKindOf: Dictionary)
		ifTrue: [ AXPLExplanation perLevel: aStringOrDictionary ]
		ifFalse: [ AXPLExplanation common: aStringOrDictionary ])
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> level [
	"① Adaptation (A): the user level that may see this field."

	^ self propertyAt: #axplLevel ifAbsent: [ #simple ]
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> level: aSymbol [
	self propertyAt: #axplLevel put: aSymbol
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> validationMessageFor: anObject [
	"nil if anObject satisfies the rules of the description (required, type,
	conditions such as bePositive or addCondition:labelled:), otherwise
	SimpleRene's error message, to show it to the user instead of silently
	refusing the input (isSatisfiedBy: only says true/false)."

	[ self validate: anObject ]
		on: SRValidationError
		do: [ :err | ^ err messageText ].
	^ nil
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> isHiddenByPsi [
	"⑭ Hidden on request (Ψ), at every level; the value is kept."
	^ self propertyAt: #axplHidden ifAbsent: [ false ]
]

{ #category : '*AXPL-Descriptions' }
SRDescription >> hiddenByPsi: aBoolean [
	self propertyAt: #axplHidden put: aBoolean
]
