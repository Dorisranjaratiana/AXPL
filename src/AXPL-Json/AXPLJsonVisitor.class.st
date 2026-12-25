"
""Concrete implementation of AXPLVisitor that produces a pure data structure
(Dictionary/Array/String/Number/Boolean, no Spec object) instead of desktop
widgets. Depends only on AXPL-Core: no trace of Spec2. It is the proof that a
web port (Seaside, or a separate JS frontend consuming this structure) does not
need to duplicate the logic of adaptation (①), explainability (②) or
reflexivity (Ψ).

The result of visit:/acceptAXPLVisitor: can be serialized directly to JSON by
any writer (NeoJSON, STON, etc.); AXPL-Json does not take sides on which one to
use.""
"
Class {
	#name : 'AXPLJsonVisitor',
	#superclass : 'AXPLVisitor',
	#category : 'AXPL-Json',
	#package : 'AXPL-Json'
}

{ #category : 'building' }
AXPLJsonVisitor >> assembleContainer: aCollectionOfItems [
	^ Dictionary new
		at: #type put: 'group';
		at: #fields put: aCollectionOfItems asArray;
		yourself
]

{ #category : 'private' }
AXPLJsonVisitor >> jsonFor: aDescription type: aTypeString [
	^ Dictionary new
		at: #label put: aDescription label;
		at: #type put: aTypeString;
		at: #level put: aDescription level asString;
		at: #help put: (aDescription commentFor: level);
		at: #value put: (aDescription read: self targetObject);
		yourself
]

{ #category : 'visiting' }
AXPLJsonVisitor >> visitBooleanDescription: aDescription [
	^ self jsonFor: aDescription type: 'boolean'
]

{ #category : 'visiting' }
AXPLJsonVisitor >> visitDateDescription: aDescription [
	| json |
	json := self jsonFor: aDescription type: 'date'.
	json at: #value put: ((json at: #value) ifNotNil: [ :d | d asString ]).
	^ json
]

{ #category : 'visiting' }
AXPLJsonVisitor >> visitNumberDescription: aDescription [
	^ self jsonFor: aDescription type: 'number'
]

{ #category : 'visiting' }
AXPLJsonVisitor >> visitPasswordDescription: aDescription [
	"The stored password is never returned to the client: a password field is
	written (POST /field), it is not read back."
	| json |
	json := self jsonFor: aDescription type: 'password'.
	json at: #value put: nil.
	^ json
]

{ #category : 'visiting' }
AXPLJsonVisitor >> visitSingleOptionDescription: aDescription [
	| json |
	json := self jsonFor: aDescription type: 'select'.
	json at: #options put: aDescription options asArray.
	^ json
]

{ #category : 'visiting' }
AXPLJsonVisitor >> visitStringDescription: aDescription [
	^ self jsonFor: aDescription type: 'string'
]
