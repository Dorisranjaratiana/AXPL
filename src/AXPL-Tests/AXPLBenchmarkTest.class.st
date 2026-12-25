"
Tests of the measurement bench (point 15), on small forms: the generated forms,
the modifications (always accepted and replayable), the median and the report.
The times themselves are not judged: they depend on the machine.
"
Class {
	#name : 'AXPLBenchmarkTest',
	#superclass : 'TestCase',
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'private' }
AXPLBenchmarkTest >> benchmark [
	^ AXPLBenchmark new
		sizes: #( 10 );
		runs: 1;
		minimumBatchTime: 2;
		modificationCount: 40;
		directory: FileSystem memory / 'mesures';
		yourself
]

{ #category : 'tests' }
AXPLBenchmarkTest >> testLesFormulairesGeneresOntLeBonNombreDeChamps [
	#( 10 100 1000 ) do: [ :size |
		| children |
		children := (AXPLBenchmarkForm classForSize: size) descriptionForAXPL children.
		self assert: children size equals: size.
		self assert: (children collect: [ :each | each axplId ]) asSet size equals: size.
		self assert: (children collect: [ :each | each label ]) asSet size equals: size ]
]

{ #category : 'tests' }
AXPLBenchmarkTest >> testLesValeursRempliesSontValidesEtRechargees [
	| framework reloaded |
	framework := AXPLFramework for: AXPLBenchmarkForm10 new.
	framework targetObject fillValues.
	framework metaContainer children do: [ :each |
		self assert: (each validationMessageFor: (each read: framework targetObject)) isNil ].
	reloaded := AXPLFramework
		fromDossierString: framework dossierStonString
		customization: framework customizationStonString.
	self assert: reloaded notCarriedLabels isEmpty.
	self assert: reloaded savedValuesById size equals: 10
]

{ #category : 'tests' }
AXPLBenchmarkTest >> testChaqueModificationAjouteUnEvenementEtSeRejoue [
	"The same modifications, replayed, give the same form."
	| framework reloaded snapshot |
	framework := AXPLFramework for: AXPLBenchmarkForm10 new.
	self benchmark applyModifications: 200 to: framework.
	self assert: framework psiEngine events size equals: 200.
	self
		assert: (framework psiEngine events collect: [ :each | each at: #op ]) asSet
		equals: #( #relabel #explain #level #required #hide #show #move ) asSet.
	reloaded := AXPLFramework for: AXPLBenchmarkForm10 new customization: framework customizationStonString.
	snapshot := [ :f |
		(f metaContainer children collect: [ :each |
			{ each label. each level. each isRequired. each isHiddenByPsi } ]) asArray ].
	self assert: (snapshot value: reloaded) equals: (snapshot value: framework)
]

{ #category : 'tests' }
AXPLBenchmarkTest >> testLesRepetitionsDoublentJusquALaDureeMinimale [
	self
		assert: (self benchmark minimumBatchTime: 50; repetitionsFor: [ :n | n * 10 ])
		equals: 8
]

{ #category : 'tests' }
AXPLBenchmarkTest >> testUneOperationRapideNeDonnePasZero [
	| count time |
	count := 0.
	time := self benchmark
		medianTimeOf: [ :x | count := count + 1 ]
		preparedBy: [ nil ].
	self assert: count > 100.
	self assert: time > 0.
	self assert: time < 1.
	self assert: (self benchmark format: 0.0000004) equals: '< 0.001'
]

{ #category : 'tests' }
AXPLBenchmarkTest >> testUneOperationNonRepetableRecoitUnSujetNeuf [
	| seen |
	seen := OrderedCollection new.
	self benchmark
		medianTimeOf: [ :subject | seen add: subject ]
		preparedFreshBy: [ Object new ].
	self assert: seen size > 1.
	self assert: seen asIdentitySet size equals: seen size
]

{ #category : 'tests' }
AXPLBenchmarkTest >> testLaMediane [
	self assert: (self benchmark median: #( 5 1 9 )) equals: 5.
	self assert: (self benchmark median: #( 4 1 3 2 )) equals: (5 / 2)
]

{ #category : 'tests' }
AXPLBenchmarkTest >> testLeRapportDonneToutesLesMesures [
	| benchmark report |
	benchmark := self benchmark.
	report := benchmark report.
	self assert: benchmark results size equals: 1.
	AXPLBenchmark measures , AXPLBenchmark tracedMeasures do: [ :measure |
		self assert: (benchmark results first at: measure key) > 0.
		self assert: (report includesSubstring: measure value) ].
	self assert: (report includesSubstring: '## Après 40 modifications')
]
