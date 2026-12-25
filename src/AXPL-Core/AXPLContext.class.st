"
A context decides which descriptions of the form to show (accepts:) and can
say why it hides one (reasonForHiding:, explainability ② applied to hiding).
Hierarchy:

	AXPLContext                    abstract
	 ├─ AXPLLevelContext           the user's level (Simple / Base / Expert)
	 ├─ AXPLRequiredOnlyContext    required fields only
	 └─ AXPLCompositeContext       several contexts at once (&)

	(AXPLContext level: #simple) & AXPLContext requiredOnly.
	(AXPLFramework for: ClientHopital new) visibleFieldsIn: (AXPLContext level: #base).

A new context = a subclass defining accepts:, reasonForHiding: and label;
the framework does not have to change.
"
Class {
	#name : 'AXPLContext',
	#superclass : 'Object',
	#category : 'AXPL-Core',
	#package : 'AXPL-Core'
}

{ #category : 'testing' }
AXPLContext class >> isAbstract [
	^ self == AXPLContext
]

{ #category : 'instance creation' }
AXPLContext class >> level: aLevel [
	^ AXPLLevelContext level: aLevel
]

{ #category : 'instance creation' }
AXPLContext class >> requiredOnly [
	^ AXPLRequiredOnlyContext new
]

{ #category : 'combining' }
AXPLContext >> & aContext [
	"Both contexts at once: a field is shown only if all of them accept it."
	^ AXPLCompositeContext with: self contexts , aContext contexts
]

{ #category : 'testing' }
AXPLContext >> accepts: aDescription [
	"Is this field shown in this context?"
	^ self subclassResponsibility
]

{ #category : 'accessing' }
AXPLContext >> contexts [
	"The elementary contexts that make up this one."
	^ { self }
]

{ #category : 'accessing' }
AXPLContext >> explanationLevel [
	"The level whose explanations ② are shown (nil if this context imposes none)."
	^ nil
]

{ #category : 'filtering' }
AXPLContext >> filter: aCollectionOfDescriptions [
	^ aCollectionOfDescriptions select: [ :each | self accepts: each ]
]

{ #category : 'filtering' }
AXPLContext >> hidden: aCollectionOfDescriptions [
	^ aCollectionOfDescriptions reject: [ :each | self accepts: each ]
]

{ #category : 'accessing' }
AXPLContext >> label [
	"Name of the context, shown to the user."
	^ self subclassResponsibility
]

{ #category : 'printing' }
AXPLContext >> printOn: aStream [
	aStream nextPutAll: self label
]

{ #category : 'explaining' }
AXPLContext >> reasonForHiding: aDescription [
	"② Why this field is hidden in this context (a sentence for the user)."
	^ self subclassResponsibility
]
