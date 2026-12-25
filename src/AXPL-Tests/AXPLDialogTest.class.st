"
The input windows (AXPLDialog) open INSIDE the AXΨL window, without ever
overflowing it. Blocking windows are driven by SpWindowSimulateOpenModal: the
block receives the opened window, checks its place, fills the areas and
validates or cancels.
"
Class {
	#name : 'AXPLDialogTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'app',
		'window',
		'seen',
		'worldExtent'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLDialogTest >> setUp [
	super setUp.
	"Without a screen (CI), Pharo's world is only 240 × 120 pixels."
	worldExtent := self currentWorld extent.
	self currentWorld extent: (worldExtent max: 1600 @ 1000).
	self currentWorld doOneCycle.
	client := ClientHopital new.
	app := AXPLFormApp new.
	app targetObject: client.
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	window := app open.
	"Without a screen, the window opens at the size of the small world: we give it
	back its own, as in a real session."
	window resize: AXPLFormApp windowWidth @ AXPLFormApp neutralHeight.
	self currentWorld doOneCycle.
	seen := OrderedCollection new
]

{ #category : 'running' }
AXPLDialogTest >> tearDown [
	window ifNotNil: [ window close ].
	self currentWorld extent: worldExtent.
	super tearDown
]

{ #category : 'helpers' }
AXPLDialogTest >> mainBounds [
	^ window adapter widget bounds
]

{ #category : 'helpers' }
AXPLDialogTest >> assertInsideMainWindow: aDialogWindowPresenter [
	| bounds |
	bounds := aDialogWindowPresenter adapter widget bounds.
	self
		assert: (self mainBounds containsRect: bounds)
		description: 'La fenêtre « ' , aDialogWindowPresenter presenter title , ' » ' , bounds printString
			, ' déborde de la fenêtre AXΨL ' , self mainBounds printString.
	"Under the menu line: it does not hide the menus."
	self assert: bounds top > app levelDropList adapter widget bounds bottom
]

{ #category : 'helpers' }
AXPLDialogTest >> during: aBlock do: aDialogBlock [
	"Runs aBlock; each blocking window opened is checked (inside the AXΨL window),
	noted in seen, then passed to aDialogBlock."
	SpWindowSimulateOpenModal
		value: [ :dialogWindow |
			self assertInsideMainWindow: dialogWindow.
			seen add: dialogWindow presenter title.
			aDialogBlock value: dialogWindow presenter ]
		during: aBlock
]

{ #category : 'helpers' }
AXPLDialogTest >> cancelDuring: aBlock [
	self during: aBlock do: [ :dialog | dialog cancel ]
]

{ #category : 'tests' }
AXPLDialogTest >> testNouveauChampEnUneSeuleFenetre [
	"Name, type, level, options and explanation in ONE window; Créer is greyed out
	as long as the name is empty."
	app levelDropList selectItem: #expert.
	self
		during: [ app runPsiCreateField ]
		do: [ :dialog |
			self deny: dialog okButton isEnabled.
			self deny: (dialog presenterAt: #options) isEnabled.
			self assert: (dialog valueAt: #level) equals: #expert.
			dialog valueAt: #label put: 'Poids'.
			self assert: dialog okButton isEnabled.
			(dialog presenterAt: #type) selectItem: 'Nombre'.
			(dialog presenterAt: #level) selectItem: #base.
			dialog valueAt: #explanation put: 'Poids en kilogrammes.'.
			dialog accept ].
	self assert: seen asArray equals: #( 'Ψ — Nouveau champ' ).
	self assert: (app psiEngine readDescription: 'Poids') level equals: #base.
	self assert: ((app psiEngine readDescription: 'Poids') isKindOf: SRNumberDescription).
	"No « Ψ : champ créé » message: the field appears, that is enough."
	self assert: app statusLabel label isEmpty
]

{ #category : 'tests' }
AXPLDialogTest >> testNouveauChampChoixAvecSesOptions [
	app levelDropList selectItem: #expert.
	self
		during: [ app runPsiCreateField ]
		do: [ :dialog |
			dialog valueAt: #label put: 'Groupe'.
			(dialog presenterAt: #type) selectItem: 'Choix'.
			self assert: (dialog presenterAt: #options) isEnabled.
			dialog valueAt: #options put: 'A, B, AB, O'.
			dialog accept ].
	self
		assert: (app psiEngine readDescription: 'Groupe') options asArray
		equals: #( 'A' 'B' 'AB' 'O' )
]

{ #category : 'tests' }
AXPLDialogTest >> testAnnulerNeCreeRien [
	| avant |
	app levelDropList selectItem: #expert.
	avant := app psiEngine traceLog size.
	self cancelDuring: [ app runPsiCreateField ].
	self assert: app psiEngine traceLog size equals: avant
]

{ #category : 'tests' }
AXPLDialogTest >> testLExplicationSeSaisitDansUneGrandeZone [
	"The explanation area has several lines and wraps: a long text is seen there in
	full, and it is saved as is."
	| long |
	long := 'Variable prioritaire pilotant l''ordonnancement de la file d''attente : un patient urgent passe avant les autres, et le médecin référent est prévenu dès son admission.'.
	app levelDropList selectItem: #expert.
	self
		during: [ app runPsiEditExplanation: 'Urgent' ]
		do: [ :dialog |
			| zone |
			zone := dialog presenterAt: #explanation.
			self assert: (dialog isLongInput: zone).
			self assert: zone isWrapWord.
			self currentWorld doOneCycle.
			self assert: zone adapter widget height >= 100.
			dialog valueAt: #explanation put: long.
			dialog accept ].
	self
		assert: ((app psiEngine readDescription: 'Urgent') commentFor: #expert)
		equals: long
]

{ #category : 'tests' }
AXPLDialogTest >> testToutesLesFenetresDeSaisieRestentDansLaFenetreAXPL [
	app levelDropList selectItem: #expert.
	client nom: 'Dupont'; prenom: 'Jean'; age: 40.
	self cancelDuring: [ app runPsiCreateField ].
	self cancelDuring: [ app runPsiRelabel: 'Nom' ].
	self cancelDuring: [ app runPsiChangeLevel: 'Nom' ].
	self cancelDuring: [ app runPsiEditExplanation: 'Nom' ].
	self cancelDuring: [ app runPsiEditOptions: 'Sexe' ].
	self cancelDuring: [ app runPsiToggleRequired: 'Sexe' ].
	self cancelDuring: [ app runPsiRemoveField: 'Sexe' ].
	self cancelDuring: [ app runReset ].
	self cancelDuring: [ app saveAs ].
	self assert: seen size equals: 9
]

{ #category : 'tests' }
AXPLDialogTest >> testChangerLeNiveauEnUneFenetre [
	"A single choice, already on the field's current level, without a second
	confirmation."
	app levelDropList selectItem: #expert.
	self
		during: [ app runPsiChangeLevel: 'Allergies' ]
		do: [ :dialog |
			self assert: (dialog valueAt: #level) equals: (app psiEngine readDescription: 'Allergies') level.
			(dialog presenterAt: #level) selectItem: #simple.
			dialog accept ].
	self assert: seen size equals: 1.
	self assert: (app psiEngine readDescription: 'Allergies') level equals: #simple
]

{ #category : 'tests' }
AXPLDialogTest >> testRenommerEnUneFenetre [
	app levelDropList selectItem: #expert.
	self
		during: [ app runPsiRelabel: 'Allergies' ]
		do: [ :dialog |
			self assert: (dialog valueAt: #value) equals: 'Allergies'.
			dialog valueAt: #value put: 'Allergies connues'.
			dialog accept ].
	self assert: seen size equals: 1.
	self assert: (app psiEngine readDescription: 'Allergies connues') notNil
]

{ #category : 'tests' }
AXPLDialogTest >> testOuvrirUnDossierDansLaFenetre [
	app levelDropList selectItem: #simple.
	client nom: 'Dupont'; prenom: 'Jean'; age: 40.
	app saveDossierAs: 'patient1'.
	client nom: 'Autre'.
	self during: [ app runOpenDossier ] do: [ :dialog |
		self assert: (dialog valueAt: #value) equals: 'patient1'.
		dialog accept ].
	self assert: app targetObject nom equals: 'Dupont'
]

{ #category : 'tests' }
AXPLDialogTest >> testDepuisLEcranDeDepartLaFenetreSAgranditPuisReprendSaTaille [
	"Without a level, the AXΨL window is too low for an input window: it grows
	during the input, then returns to its size."
	| avant |
	avant := window adapter widget extent.
	self cancelDuring: [ app runReset ].
	self assert: seen size equals: 1.
	self assert: window adapter widget extent equals: avant
]

{ #category : 'tests' }
AXPLDialogTest >> testLesMessagesSOuvrentDansLaFenetre [
	| message |
	app levelDropList selectItem: #expert.
	message := app tell: 'Aucune modification Ψ à annuler.' title: 'Annuler Ψ'.
	[ self assertInsideMainWindow: message ] ensure: [ message close ].
	message := app openGuide.
	[ self assertInsideMainWindow: message ] ensure: [ message close ].
	message := app tell: (String new: 2000 withAll: $x) title: 'Long'.
	[ self assertInsideMainWindow: message ] ensure: [ message close ]
]

{ #category : 'tests' }
AXPLDialogTest >> testUnChampChoixSansOptionEstRefuse [
	app levelDropList selectItem: #expert.
	[ app createFieldNamed: 'Groupe' type: 'Choix' level: #simple options: ' , ' explanation: '' ]
		on: ProvideAnswerNotification
		do: [ :n |
			self assert: (n messageText includesSubstring: 'au moins une option').
			n resume: true ].
	self assert: (app psiEngine readDescription: 'Groupe') isNil
]

{ #category : 'tests' }
AXPLDialogTest >> testBoutonsEnFrancais [
	| dialog labels |
	app levelDropList selectItem: #expert.
	self during: [ app runPsiRemoveField: 'Sexe' ] do: [ :d |
		dialog := d.
		labels := d window buttons collect: [ :each | each label asString ].
		d cancel ].
	self assert: labels asArray equals: #( 'Annuler' 'Supprimer' ).
	self assert: (app psiEngine readDescription: 'Sexe') notNil
]

{ #category : 'helpers' }
AXPLDialogTest >> assertLastFieldVisible [
	"The last field of the form is entirely inside the window."
	| last |
	self currentWorld doOneCycle.
	last := app formPresenter layout presenters last adapter widget.
	self
		assert: last bottom <= (window adapter widget bottom - 4)
		description: 'Dernier champ coupé : bas ' , last bottom printString , ', fenêtre '
			, window adapter widget bottom printString
]

{ #category : 'tests' }
AXPLDialogTest >> testApresUnNouveauChampLaFenetreGrandit [
	"Regression: the field created in Expert was cut off at the bottom of the
	window."
	| avant |
	app levelDropList selectItem: #expert.
	self currentWorld doOneCycle.
	avant := window adapter widget height.
	self
		during: [ app runPsiCreateField ]
		do: [ :dialog |
			dialog valueAt: #label put: 'Groupe sanguin'.
			dialog accept ].
	self assertLastFieldVisible.
	self assert: window adapter widget height > avant.
	self assert: app statusLabel isVisible not
]

{ #category : 'tests' }
AXPLDialogTest >> testUnMessageNeCoupePasLeDernierChamp [
	"Regression: the status line appeared after the window was measured and pushed
	the last field out of the window."
	app levelDropList selectItem: #expert.
	client nom: 'Dupont'; prenom: 'Jean'; age: 40.
	[ app saveAs ] valueSupplyingAnswer: 'patient1'.
	self assert: app statusLabel isVisible.
	self assertLastFieldVisible.
	app showStatus: ''.
	self assertLastFieldVisible
]

{ #category : 'tests' }
AXPLDialogTest >> testSurUnPetitEcranLeFormulaireDefile [
	"Taller than the screen: the window stops at the edge of the screen and the form
	scrolls instead of being cut off."
	self currentWorld extent: 1600 @ 500.
	self currentWorld doOneCycle.
	app levelDropList selectItem: #expert.
	self currentWorld doOneCycle.
	self assert: window adapter widget height <= app maxWindowHeight.
	self assert: (app bodyContainer adapter widget allMorphs anySatisfy: [ :m |
		m isKindOf: GeneralScrollPaneMorph ])
]
