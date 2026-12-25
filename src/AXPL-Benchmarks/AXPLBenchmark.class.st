"
Measurements of the prototype (point 15). For forms of 10, 100 and 1000 fields:
- generation: descriptions, facade and filtering at the most privileged level;
- interface generation: the AXΨL window builds its Spec presenters (without
  showing them on screen);
- one Ψ modification (a renaming);
- recalculation of the « Pourquoi ce champ ? » explanation from the trace;
- saving (customization and record, on disk) and reloading;
then the same size and time measurements after 1000 modifications.

Each time is the median of several runs (runs, 11 by default), after one
uncounted warm-up run and a garbage collection before each measurement. A fast
operation is repeated until a batch lasts at least minimumBatchTime (50 ms by
default) and the batch time is divided by the number of repetitions: on Windows
the clock only advances by 1 ms. Usage:

  AXPLBenchmark new report.                        ""everything, then the report""
  (AXPLBenchmark new sizes: #(10 100); runs: 5; yourself) report.
"
Class {
	#name : 'AXPLBenchmark',
	#superclass : 'Object',
	#instVars : [
		'sizes',
		'runs',
		'modificationCount',
		'directory',
		'results',
		'minimumBatchTime'
	],
	#category : 'AXPL-Benchmarks',
	#package : 'AXPL-Benchmarks'
}

{ #category : 'instance creation' }
AXPLBenchmark class >> measures [
	"The rows of the report: result key -> heading."
	^ {
		#generation -> 'Génération des descriptions et filtrage (ms)'.
		#interface -> 'Génération de l''interface Spec (ms)'.
		#modification -> 'Une modification Ψ (ms)'.
		#explanation -> 'Recalcul de l''explication (ms)'.
		#save -> 'Enregistrement (ms)'.
		#reload -> 'Rechargement (ms)'.
		#dossierSize -> 'Fichier du dossier (Kio)'.
		#customizationSize -> 'Fichier de personnalisation (Kio)' }
]

{ #category : 'instance creation' }
AXPLBenchmark class >> tracedMeasures [
	"The rows measured after the modifications."
	^ {
		#tracedCustomizationSize -> 'Fichier de personnalisation (Kio)'.
		#tracedExplanation -> 'Recalcul de l''explication (ms)'.
		#tracedSave -> 'Enregistrement (ms)'.
		#tracedReload -> 'Rechargement (ms)' }
]

{ #category : 'accessing' }
AXPLBenchmark >> sizes [
	^ sizes ifNil: [ #( 10 100 1000 ) ]
]

{ #category : 'accessing' }
AXPLBenchmark >> sizes: aCollection [
	sizes := aCollection asArray
]

{ #category : 'accessing' }
AXPLBenchmark >> runs [
	^ runs ifNil: [ 11 ]
]

{ #category : 'accessing' }
AXPLBenchmark >> runs: anInteger [
	runs := anInteger
]

{ #category : 'accessing' }
AXPLBenchmark >> minimumBatchTime [
	"In milliseconds: how long a batch of repetitions lasts at least."
	^ minimumBatchTime ifNil: [ 50 ]
]

{ #category : 'accessing' }
AXPLBenchmark >> minimumBatchTime: aNumber [
	minimumBatchTime := aNumber
]

{ #category : 'accessing' }
AXPLBenchmark >> modificationCount [
	^ modificationCount ifNil: [ 1000 ]
]

{ #category : 'accessing' }
AXPLBenchmark >> modificationCount: anInteger [
	modificationCount := anInteger
]

{ #category : 'accessing' }
AXPLBenchmark >> directory [
	"Where to write the measured files: a real folder on disk."
	^ directory ifNil: [ directory := FileLocator temp asFileReference / 'axpl-benchmarks' ]
]

{ #category : 'accessing' }
AXPLBenchmark >> directory: aFileReference [
	directory := aFileReference asFileReference
]

{ #category : 'accessing' }
AXPLBenchmark >> results [
	"A Dictionary per size (#fields, then the keys of measures and tracedMeasures),
	after run."
	^ results ifNil: [ #() ]
]

{ #category : 'running' }
AXPLBenchmark >> run [
	results := self sizes collect: [ :size | self measureSize: size ].
	self directory exists ifTrue: [ self directory ensureDeleteAll ]
]

{ #category : 'running' }
AXPLBenchmark >> measureSize: aSize [
	| result class explained traced tracedField |
	class := AXPLBenchmarkForm classForSize: aSize.
	result := Dictionary new.
	result at: #fields put: aSize.
	result at: #generation put: (self
		medianTimeOf: [ :x | (AXPLFramework for: class new) visibleFieldsAt: AXPLFormBuilder mostPrivilegedLevel ]
		preparedBy: [ nil ]).
	result at: #interface put: (self
		medianTimeOf: [ :app | app levelDropList selectItem: AXPLFormBuilder mostPrivilegedLevel ]
		preparedFreshBy: [ AXPLFormApp new targetObject: class new; yourself ]).
	"Renaming there and back can be repeated: one application is two modifications."
	result at: #modification put: (self
		medianTimeOf: [ :pair |
			pair key relabelDescription: pair value to: 'Champ renommé'.
			pair key relabelDescription: 'Champ renommé' to: pair value ]
		preparedBy: [ (AXPLFramework for: class new) psiEngine -> ('Champ ' , (aSize // 2) printString) ]) / 2.
	explained := self frameworkWithShortHistory: class.
	result at: #explanation put: (self explanationTimeOf: explained key field: explained value).
	self measureFilesOf: explained key into: result keys: #( #save #reload #dossierSize #customizationSize ).
	traced := self frameworkFor: class.
	tracedField := traced psiEngine fields first.
	self applyModifications: self modificationCount to: traced.
	result at: #tracedExplanation put: (self explanationTimeOf: traced field: tracedField).
	self measureFilesOf: traced into: result keys: #( #tracedSave #tracedReload #tracedDossierSize #tracedCustomizationSize ).
	^ result
]

{ #category : 'private' }
AXPLBenchmark >> frameworkFor: aFormClass [
	| framework |
	framework := AXPLFramework for: aFormClass new.
	framework targetObject fillValues.
	^ framework
]

{ #category : 'private' }
AXPLBenchmark >> frameworkWithShortHistory: aFormClass [
	"A form with one field that has a short history; answers the facade and this
	field."
	| framework engine field |
	framework := self frameworkFor: aFormClass.
	engine := framework psiEngine.
	field := engine fields first.
	engine relabelDescription: field label to: 'Champ suivi'.
	engine updateExplanation: field label forLevel: #simple with: 'Explication révisée'.
	engine setLevel: AXPLFormBuilder levels second ofDescription: field label.
	engine hide: field label.
	engine show: field label.
	^ framework -> field
]

{ #category : 'private' }
AXPLBenchmark >> explanationTimeOf: aFramework field: aDescription [
	| app command |
	app := AXPLFormApp new framework: aFramework; yourself.
	command := (AXPLExplainFieldCommand on: aDescription) context: app.
	^ self medianTimeOf: [ :x | command explanationText ] preparedBy: [ nil ]
]

{ #category : 'private' }
AXPLBenchmark >> measureFilesOf: aFramework into: aResult keys: someKeys [
	"Saving and reloading times, and sizes of the two files."
	| dossier customization |
	dossier := self directory / 'dossier.ston'.
	customization := self directory / 'personnalisation.ston'.
	aResult at: someKeys first put: (self
		medianTimeOf: [ :x |
			AXPLFramework write: aFramework customizationStonString to: customization.
			AXPLFramework write: aFramework dossierStonString to: dossier ]
		preparedBy: [ nil ]).
	aResult at: someKeys second put: (self
		medianTimeOf: [ :x |
			AXPLFramework fromDossierString: dossier contents customization: customization contents ]
		preparedBy: [ nil ]).
	aResult at: someKeys third put: dossier size / 1024.0.
	aResult at: someKeys fourth put: customization size / 1024.0
]

{ #category : 'modifications' }
AXPLBenchmark >> applyModifications: aCount to: aFramework [
	"aCount varied Ψ modifications, always accepted, the same at each run: each adds
	exactly one event to the trace."
	| engine fields |
	engine := aFramework psiEngine.
	fields := engine fields.
	1 to: aCount do: [ :i |
		self modify: (fields at: i * 7 \\ fields size + 1) with: engine step: i ]
]

{ #category : 'private' }
AXPLBenchmark >> modify: aDescription with: anEngine step: anIndex [
	| label kind levels rename |
	label := aDescription label.
	levels := AXPLFormBuilder levels.
	kind := anIndex \\ 6.
	rename := [ anEngine relabelDescription: label to: 'Champ ' , aDescription axplId , ' v' , anIndex printString ].
	kind = 0 ifTrue: [ ^ rename value ].
	kind = 1 ifTrue: [
		^ anEngine updateExplanation: label forLevel: levels first with: 'Explication révisée ' , anIndex printString ].
	aDescription isRequired ifTrue: [ ^ anEngine setRequired: false ofDescription: label ].
	kind = 2 ifTrue: [
		^ anEngine setLevel: (levels at: (levels indexOf: aDescription level) \\ levels size + 1) ofDescription: label ].
	kind = 3 ifTrue: [
		^ aDescription isHiddenByPsi ifTrue: [ anEngine show: label ] ifFalse: [ anEngine hide: label ] ].
	kind = 4 ifTrue: [
		(anEngine canMove: label by: 1) ifTrue: [ ^ anEngine moveDown: label ].
		(anEngine canMove: label by: -1) ifTrue: [ ^ anEngine moveUp: label ].
		^ rename value ].
	(aDescription level = levels first and: [ aDescription isHiddenByPsi not ])
		ifTrue: [ anEngine setRequired: true ofDescription: label ]
		ifFalse: [ rename value ]
]

{ #category : 'measuring' }
AXPLBenchmark >> medianTimeOf: aBlock preparedBy: aSetupBlock [
	"The median, in milliseconds, of one application of aBlock to what aSetupBlock
	answers (not measured), after a warm-up. aBlock must do the same work when
	applied again to the same subject: each run times enough applications in a
	row and divides, because on Windows the clock only advances by 1 ms."
	| subject count times |
	subject := aSetupBlock value.
	aBlock value: subject.
	count := self repetitionsFor: [ :n |
		self millisecondsFor: [ n timesRepeat: [ aBlock value: subject ] ] ].
	times := (1 to: self runs) collect: [ :run |
		| each |
		each := aSetupBlock value.
		(self millisecondsFor: [ count timesRepeat: [ aBlock value: each ] ]) / count ].
	^ self median: times
]

{ #category : 'measuring' }
AXPLBenchmark >> medianTimeOf: aBlock preparedFreshBy: aSetupBlock [
	"Like medianTimeOf:preparedBy:, for a block that cannot be applied twice to
	the same subject: every application gets its own, all prepared before the
	clock starts."
	| batch count times |
	aBlock value: aSetupBlock value.
	batch := [ :n |
		| subjects |
		subjects := (1 to: n) collect: [ :i | aSetupBlock value ].
		self millisecondsFor: [ subjects do: aBlock ] ].
	count := self repetitionsFor: batch.
	times := (1 to: self runs) collect: [ :run | (batch value: count) / count ].
	^ self median: times
]

{ #category : 'measuring' }
AXPLBenchmark >> repetitionsFor: aBatchBlock [
	"Doubles the number of applications until a batch (aBatchBlock answers its
	duration) lasts at least minimumBatchTime."
	| count |
	count := 1.
	[ (aBatchBlock value: count) < self minimumBatchTime ] whileTrue: [ count := count * 2 ].
	^ count
]

{ #category : 'measuring' }
AXPLBenchmark >> millisecondsFor: aBlock [
	| start |
	Smalltalk garbageCollect.
	start := Time microsecondClockValue.
	aBlock value.
	^ (Time microsecondClockValue - start) / 1000.0
]

{ #category : 'measuring' }
AXPLBenchmark >> median: aCollection [
	| sorted middle |
	sorted := aCollection asSortedCollection asArray.
	middle := sorted size // 2.
	^ sorted size odd
		ifTrue: [ sorted at: middle + 1 ]
		ifFalse: [ (sorted at: middle) + (sorted at: middle + 1) / 2 ]
]

{ #category : 'reporting' }
AXPLBenchmark >> report [
	"The report in Markdown (runs the measurements if not done yet)."
	results ifNil: [ self run ].
	^ String streamContents: [ :s |
		s nextPutAll: '# Mesures AXPL'; lf; lf.
		s nextPutAll: SystemVersion current printString;
			nextPutAll: ' · '; nextPutAll: Smalltalk os platformName asString;
			nextPutAll: ' · médiane de '; print: self runs;
			nextPutAll: ' exécutions, après un échauffement.'; lf.
		s nextPutAll: 'Les opérations rapides sont répétées pendant au moins ';
			print: self minimumBatchTime;
			nextPutAll: ' ms, puis la durée est divisée par le nombre de répétitions.'; lf.
		s nextPutAll: 'L''interface est construite sans être affichée à l''écran.'; lf; lf.
		self writeTable: self class measures on: s.
		s lf; nextPutAll: '## Après '; print: self modificationCount; nextPutAll: ' modifications'; lf; lf.
		self writeTable: self class tracedMeasures on: s ]
]

{ #category : 'reporting' }
AXPLBenchmark >> writeTable: someMeasures on: aStream [
	aStream nextPutAll: '| Nombre de champs |'.
	self results do: [ :each | aStream nextPutAll: ' '; print: (each at: #fields); nextPutAll: ' |' ].
	aStream lf; nextPutAll: '|---|'.
	self results do: [ :each | aStream nextPutAll: '---:|' ].
	aStream lf.
	someMeasures do: [ :measure |
		aStream nextPutAll: '| '; nextPutAll: measure value; nextPutAll: ' |'.
		self results do: [ :each |
			aStream nextPutAll: ' '; nextPutAll: (self format: (each at: measure key)); nextPutAll: ' |' ].
		aStream lf ]
]

{ #category : 'reporting' }
AXPLBenchmark >> format: aNumber [
	"Always written the same way: 3 decimals under 1, 1 above 100. A value too
	small for 3 decimals is not written as zero."
	aNumber < 0.001 ifTrue: [ ^ '< 0.001' ].
	aNumber < 1 ifTrue: [ ^ aNumber printShowingDecimalPlaces: 3 ].
	aNumber < 100 ifTrue: [ ^ aNumber printShowingDecimalPlaces: 2 ].
	^ aNumber printShowingDecimalPlaces: 1
]
