"
Form generated for the measurements (point 15): fieldCount fields of various
types (text, number, yes/no, date, choice), spread over the three levels, each
with one explanation per level, like the forms of AXPL-Examples. Values are
stored in #properties.

One subclass per size (10, 100, 1000): loading a record finds the class by its
name.
"
Class {
	#name : 'AXPLBenchmarkForm',
	#superclass : 'Object',
	#instVars : [
		'properties'
	],
	#category : 'AXPL-Benchmarks',
	#package : 'AXPL-Benchmarks'
}

{ #category : 'instance creation' }
AXPLBenchmarkForm class >> classForSize: anInteger [
	^ self subclasses
		detect: [ :each | each fieldCount = anInteger ]
		ifNone: [ Error signal: 'Aucun formulaire de mesure à ' , anInteger printString , ' champs.' ]
]

{ #category : 'accessing' }
AXPLBenchmarkForm class >> fieldCount [
	^ self subclassResponsibility
]

{ #category : 'descriptions' }
AXPLBenchmarkForm class >> descriptionForAXPL [
	| container |
	container := SRPriorityContainer new label: 'Formulaire de mesure (' , self fieldCount printString , ' champs)'.
	1 to: self fieldCount do: [ :i | container add: (self descriptionAt: i) ].
	^ container
]

{ #category : 'private' }
AXPLBenchmarkForm class >> descriptionAt: anIndex [
	| key description level |
	key := ('champ' , anIndex printString) asSymbol.
	description := ({ SRStringDescription. SRNumberDescription. SRBooleanDescription.
		SRDateDescription. SRSingleOptionDescription } at: anIndex - 1 \\ 5 + 1) new.
	level := AXPLFormBuilder levels at: anIndex - 1 \\ AXPLFormBuilder levels size + 1.
	description
		label: 'Champ ' , anIndex printString;
		priority: anIndex * 10;
		level: level;
		accessor: (SRPluggableAccessor
			read: [ :model | model properties at: key ifAbsent: [ nil ] ]
			write: [ :model :value | model properties at: key put: value ]).
	(description isKindOf: SRSingleOptionDescription) ifTrue: [ description options: #( 'A' 'B' 'C' ) ].
	description axplId: key.
	description explanation: (Dictionary new
		at: #simple put: 'Explication simple du champ ' , anIndex printString;
		at: #base put: 'Explication détaillée du champ ' , anIndex printString;
		at: #expert put: 'Explication experte du champ ' , anIndex printString;
		yourself).
	^ description
]

{ #category : 'accessing' }
AXPLBenchmarkForm >> properties [
	^ properties ifNil: [ properties := Dictionary new ]
]

{ #category : 'initialization' }
AXPLBenchmarkForm >> fillValues [
	"A valid value in each field, to measure a filled record."
	self class descriptionForAXPL children doWithIndex: [ :description :i |
		description write: (self sampleValueFor: description index: i) to: self ]
]

{ #category : 'private' }
AXPLBenchmarkForm >> sampleValueFor: aDescription index: anIndex [
	(aDescription isKindOf: SRStringDescription) ifTrue: [ ^ 'valeur ' , anIndex printString ].
	(aDescription isKindOf: SRNumberDescription) ifTrue: [ ^ anIndex ].
	(aDescription isKindOf: SRBooleanDescription) ifTrue: [ ^ anIndex odd ].
	(aDescription isKindOf: SRDateDescription) ifTrue: [ ^ Date year: 2027 month: 3 day: 14 ].
	^ aDescription options first
]
