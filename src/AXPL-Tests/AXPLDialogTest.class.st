"
Les fenêtres de saisie (AXPLDialog) s'ouvrent DANS la fenêtre AXΨL, sans
jamais en déborder. Les fenêtres bloquantes sont pilotées par
SpWindowSimulateOpenModal : le bloc reçoit la fenêtre ouverte, vérifie
sa place, remplit les zones et valide ou annule.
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
	"Sans écran (CI), le monde de Pharo ne fait que 240 × 120 pixels."
	worldExtent := self currentWorld extent.
	self currentWorld extent: (worldExtent max: 1600 @ 1000).
	self currentWorld doOneCycle.
	client := ClientHopital new.
	app := AXPLFormApp new.
	app targetObject: client.
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	window := app open.
	"Sans écran, la fenêtre s'ouvre à la taille du petit monde : on lui
	rend la sienne, comme dans une vraie session."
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
	"Sous la ligne des menus : elle ne les cache pas."
	self assert: bounds top > app levelDropList adapter widget bounds bottom
]

{ #category : 'helpers' }
AXPLDialogTest >> during: aBlock do: aDialogBlock [
	"Lance aBlock ; chaque fenêtre bloquante ouverte est vérifiée (dans
	la fenêtre AXΨL), notée dans seen, puis passée à aDialogBlock."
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
	"Nom, type, niveau, options et explication dans UNE fenêtre ; Créer
	est grisé tant que le nom est vide."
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
	"Pas de message « Ψ : champ créé » : le champ apparaît, cela suffit."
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
	"La zone d'explication a plusieurs lignes et revient à la ligne : un long
	texte s'y voit en entier, et il est enregistré tel quel."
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
	"Un seul choix, déjà sur le niveau actuel du champ, sans seconde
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
	"Sans niveau, la fenêtre AXΨL est trop basse pour une fenêtre de
	saisie : elle s'agrandit le temps de la saisie, puis reprend sa taille."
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
	"Le dernier champ du formulaire est entier dans la fenêtre."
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
	"Régression : le champ créé en Expert était coupé en bas de la fenêtre."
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
	"Régression : la ligne d'état apparaissait après la mesure de la
	fenêtre et poussait le dernier champ hors de la fenêtre."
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
	"Plus haut que l'écran : la fenêtre s'arrête au bord de l'écran et
	le formulaire défile au lieu d'être coupé."
	self currentWorld extent: 1600 @ 500.
	self currentWorld doOneCycle.
	app levelDropList selectItem: #expert.
	self currentWorld doOneCycle.
	self assert: window adapter widget height <= app maxWindowHeight.
	self assert: (app bodyContainer adapter widget allMorphs anySatisfy: [ :m |
		m isKindOf: GeneralScrollPaneMorph ])
]
