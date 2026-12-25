"
Tests of the « texte non revu » warning: the written explanation of a field is
flagged when a renaming, or a change of options, level or obligation, is more
recent than it; a new explanation or « Marquer comme revu » removes the flag.
The date is fixed (clock:), so events can only be ordered by their number.
"
Class {
	#name : 'AXPLReviewTest',
	#superclass : 'TestCase',
	#instVars : [
		'framework',
		'engine'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLReviewTest >> setUp [
	super setUp.
	framework := AXPLFramework for: ClientHopital new.
	engine := framework psiEngine.
	engine author: 'Doris'.
	engine clock: [ DateAndTime year: 2027 month: 3 day: 14 hour: 9 minute: 5 second: 0 ]
]

{ #category : 'private' }
AXPLReviewTest >> field: aLabel [
	^ engine readDescription: aLabel
]

{ #category : 'private' }
AXPLReviewTest >> unreviewed: aLabel [
	^ engine unreviewedLevelsOf: (self field: aLabel)
]

{ #category : 'private' }
AXPLReviewTest >> app [
	| app |
	app := AXPLFormApp new.
	app framework: framework.
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	^ app
]

{ #category : 'private' }
AXPLReviewTest >> explain: aLabel in: anApp [
	^ ((AXPLExplainFieldCommand on: (self field: aLabel)) context: anApp) explanationText
]

{ #category : 'tests' }
AXPLReviewTest >> testSansModificationRienNEstSignale [
	self assert: (self unreviewed: 'Nom') isEmpty
]

{ #category : 'tests' }
AXPLReviewTest >> testUnRenommageSignaleLeTexteATousLesNiveaux [
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	self assert: (self unreviewed: 'Nom de naissance') equals: #( #simple #base #expert ).
	self
		assert: ((engine unreviewedChangesOf: (self field: 'Nom de naissance') forLevel: #simple)
			collect: [ :each | each at: #op ]) asArray
		equals: #( #relabel )
]

{ #category : 'tests' }
AXPLReviewTest >> testUnNiveauQuiNeVoitPasLeChampNEstPasSignale [
	engine relabelDescription: 'Allergies' to: 'Risques allergiques'.
	self assert: (self unreviewed: 'Risques allergiques') equals: #( #expert )
]

{ #category : 'tests' }
AXPLReviewTest >> testNiveauObligationEtChoixSignalent [
	engine setLevel: #simple ofDescription: 'Allergies'.
	self assert: (self unreviewed: 'Allergies') isNotEmpty.
	engine undoLast.
	engine setRequired: false ofDescription: 'Nom'.
	self assert: (self unreviewed: 'Nom') isNotEmpty.
	engine createSelectionField: 'Couleur' options: #( 'Rouge' 'Vert' ) level: #simple explanation: 'Au choix.'.
	self assert: (self unreviewed: 'Couleur') isEmpty.
	engine setOptions: #( 'Rouge' 'Bleu' ) ofDescription: 'Couleur'.
	self assert: (self unreviewed: 'Couleur') isNotEmpty
]

{ #category : 'tests' }
AXPLReviewTest >> testMonterOuMasquerNeSignalePas [
	engine moveDown: 'Nom'.
	engine createField: 'Note' type: SRStringDescription level: #simple explanation: 'Libre.'.
	engine hide: 'Note'.
	engine show: 'Note'.
	self assert: (self unreviewed: 'Nom') isEmpty.
	self assert: (self unreviewed: 'Note') isEmpty
]

{ #category : 'tests' }
AXPLReviewTest >> testSansTexteRienNEstSignale [
	engine createField: 'Note' type: SRStringDescription level: #simple.
	engine relabelDescription: 'Note' to: 'Remarque'.
	self assert: (self unreviewed: 'Remarque') isEmpty
]

{ #category : 'tests' }
AXPLReviewTest >> testUneNouvelleExplicationRetireLeSignalement [
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	engine updateExplanation: 'Nom de naissance' with: 'Le nom à la naissance.'.
	self assert: (self unreviewed: 'Nom de naissance') isEmpty.
	engine undoLast.
	self assert: (self unreviewed: 'Nom de naissance') equals: #( #simple #base #expert )
]

{ #category : 'tests' }
AXPLReviewTest >> testUneExplicationDUnNiveauNeCouvreQueLui [
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	engine updateExplanation: 'Nom de naissance' forLevel: #simple with: 'Le nom à la naissance.'.
	self assert: (self unreviewed: 'Nom de naissance') equals: #( #base #expert )
]

{ #category : 'tests' }
AXPLReviewTest >> testAnnulerLeRenommageRetireLeSignalement [
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	engine undoLast.
	self assert: (self unreviewed: 'Nom') isEmpty
]

{ #category : 'tests' }
AXPLReviewTest >> testMarquerCommeRevu [
	| history |
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	engine markReviewed: 'Nom de naissance'.
	self assert: (self unreviewed: 'Nom de naissance') isEmpty.
	history := engine historySentencesOf: (self field: 'Nom de naissance').
	self
		assert: history last
		equals: 'explication des niveaux Simple, Base et Expert relue le 14/03/2027 à 09:05'.
	self assert: engine lastUndoableChange equals: 'Explication relue : Nom de naissance'.
	engine undoLast.
	self assert: (self unreviewed: 'Nom de naissance') equals: #( #simple #base #expert )
]

{ #category : 'tests' }
AXPLReviewTest >> testUneModificationApresLaRelectureSignaleDeNouveau [
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	engine markReviewed: 'Nom de naissance'.
	engine setRequired: false ofDescription: 'Nom de naissance'.
	self
		assert: ((engine unreviewedChangesOf: (self field: 'Nom de naissance') forLevel: #simple)
			collect: [ :each | each at: #op ]) asArray
		equals: #( #required )
]

{ #category : 'tests' }
AXPLReviewTest >> testRienARevoirNeTraceRien [
	engine markReviewed: 'Nom'.
	engine markReviewed: 'Champ inconnu'.
	self assert: engine events isEmpty
]

{ #category : 'tests' }
AXPLReviewTest >> testIdentiqueApresRechargement [
	| saved reloaded |
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	engine markReviewed: 'Nom de naissance'.
	engine relabelDescription: 'Allergies' to: 'Risques allergiques'.
	saved := framework customizationStonString.
	self assert: ((STON fromString: saved) at: #version) equals: 2.
	reloaded := AXPLFramework for: ClientHopital new customization: saved.
	self
		assert: (reloaded psiEngine unreviewedLevelsOf: (reloaded psiEngine readDescription: 'Nom de naissance'))
		equals: #(  ).
	self
		assert: (reloaded psiEngine unreviewedLevelsOf: (reloaded psiEngine readDescription: 'Risques allergiques'))
		equals: #( #expert ).
	self assert: reloaded psiEngine traceText equals: engine traceText.
	self assert: reloaded customizationStonString equals: saved
]

{ #category : 'tests' }
AXPLReviewTest >> testPourquoiCeChampAvertit [
	| app text |
	app := self app.
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	text := self explain: 'Nom de naissance' in: app.
	self assert: (text includesSubstring: 'Attention : texte non revu depuis :').
	self assert: (text includesSubstring: '- Renommé de « Nom » en « Nom de naissance »').
	app levelDropList selectItem: #expert.
	text := self explain: 'Nom de naissance' in: app.
	self assert: (text includesSubstring: 'Attention : texte non revu (Simple, Base et Expert) depuis :').
	engine markReviewed: 'Nom de naissance'.
	self deny: ((self explain: 'Nom de naissance' in: app) includesSubstring: 'non revu')
]

{ #category : 'tests' }
AXPLReviewTest >> testLaCommandeMontreLesTextesEtDemandeConfirmation [
	| app command questions answer |
	app := self app.
	app levelDropList selectItem: #expert.
	command := (AXPLReviewExplanationFieldCommand on: (self field: 'Nom')) context: app.
	self deny: command canBeExecuted.
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	self assert: command canBeExecuted.
	questions := OrderedCollection new.
	answer := false.
	[
	command execute.
	self assert: (self unreviewed: 'Nom de naissance') isNotEmpty.
	answer := true.
	command execute ]
		on: ProvideAnswerNotification
		do: [ :notification |
			questions add: notification messageText.
			notification resume: answer ].
	self assert: (self unreviewed: 'Nom de naissance') isEmpty.
	self deny: command canBeExecuted.
	#( #simple #base #expert ) do: [ :level |
		self assert: (questions first includesSubstring: ((self field: 'Nom de naissance') commentFor: level)) ]
]
