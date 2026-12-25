"
Mesures du prototype (point 15). Pour des formulaires de 10, 100 et 1000
champs :
- génération : descriptions, façade et filtrage au niveau le plus privilégié ;
- génération de l'interface : la fenêtre AXΨL construit ses présentateurs
  Spec (sans les afficher à l'écran) ;
- une modification Ψ (un renommage) ;
- recalcul de l'explication « Pourquoi ce champ ? » depuis la trace ;
- enregistrement (personnalisation et dossier, sur disque) et rechargement ;
puis les mêmes mesures de taille et de temps après 1000 modifications.

Chaque temps est la médiane de plusieurs exécutions (runs, 11 par défaut),
après une exécution d'échauffement non comptée et un ramasse-miettes avant
chaque mesure. Utilisation :

  AXPLBenchmark new report.                        ""tout, puis le rapport""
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
		'results'
	],
	#category : 'AXPL-Benchmarks',
	#package : 'AXPL-Benchmarks'
}

{ #category : 'instance creation' }
AXPLBenchmark class >> measures [
	"Les lignes du rapport : clé du résultat -> libellé."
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
	"Les lignes mesurées après les modifications."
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
AXPLBenchmark >> modificationCount [
	^ modificationCount ifNil: [ 1000 ]
]

{ #category : 'accessing' }
AXPLBenchmark >> modificationCount: anInteger [
	modificationCount := anInteger
]

{ #category : 'accessing' }
AXPLBenchmark >> directory [
	"Où écrire les fichiers mesurés : un vrai dossier sur disque."
	^ directory ifNil: [ directory := FileLocator temp asFileReference / 'axpl-benchmarks' ]
]

{ #category : 'accessing' }
AXPLBenchmark >> directory: aFileReference [
	directory := aFileReference asFileReference
]

{ #category : 'accessing' }
AXPLBenchmark >> results [
	"Un Dictionary par taille (#fields, puis les clés de measures et
	tracedMeasures), après run."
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
		preparedBy: [ AXPLFormApp new targetObject: class new; yourself ]).
	result at: #modification put: (self
		medianTimeOf: [ :pair | pair key relabelDescription: pair value to: 'Champ renommé' ]
		preparedBy: [ (AXPLFramework for: class new) psiEngine -> ('Champ ' , (aSize // 2) printString) ]).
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
	"Un formulaire dont un champ a une courte histoire ; rend la façade et ce champ."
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
	"Temps d'enregistrement et de rechargement, et tailles des deux fichiers."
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
	"aCount modifications Ψ variées et toujours acceptées, les mêmes à chaque
	exécution : chacune ajoute exactement un événement à la trace."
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
	"La médiane, en millisecondes, de aBlock appliqué à ce que rend
	aSetupBlock (non mesuré), après un échauffement."
	| times |
	aBlock value: aSetupBlock value.
	times := (1 to: self runs) collect: [ :run |
		| subject start |
		subject := aSetupBlock value.
		Smalltalk garbageCollect.
		start := Time microsecondClockValue.
		aBlock value: subject.
		(Time microsecondClockValue - start) / 1000.0 ].
	^ self median: times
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
	"Le rapport en Markdown (lance les mesures si ce n'est pas fait)."
	results ifNil: [ self run ].
	^ String streamContents: [ :s |
		s nextPutAll: '# Mesures AXPL'; lf; lf.
		s nextPutAll: SystemVersion current printString;
			nextPutAll: ' · '; nextPutAll: Smalltalk os platformName asString;
			nextPutAll: ' · médiane de '; print: self runs;
			nextPutAll: ' exécutions, après un échauffement.'; lf.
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
	"Toujours la même écriture : 3 décimales sous 1, 1 au-delà de 100."
	aNumber < 1 ifTrue: [ ^ aNumber printShowingDecimalPlaces: 3 ].
	aNumber < 100 ifTrue: [ ^ aNumber printShowingDecimalPlaces: 2 ].
	^ aNumber printShowingDecimalPlaces: 1
]
