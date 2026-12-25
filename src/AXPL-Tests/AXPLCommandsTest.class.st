"
Tests of commands and menus: Commander2 commands generated from the
descriptions, and the menu bar Spec builds with them in the AXPLFormApp window.
No dialog is opened: we check which commands exist, when they are executable,
and what they produce.
"
Class {
	#name : 'AXPLCommandsTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'app'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLCommandsTest >> setUp [
	super setUp.
	client := ClientHopital new.
	app := AXPLFormApp new.
	app targetObject: client.
	"Records and customization stay in memory: those of the image do not count."
	app dossiersDirectory: FileSystem memory / 'dossiers'
]

{ #category : 'private' }
AXPLCommandsTest >> menu [
	^ app rootCommandsGroup / 'Menu'
]

{ #category : 'private' }
AXPLCommandsTest >> namesIn: aCommandGroup [
	^ (aCommandGroup entries collect: [ :each | each name ]) asArray
]

{ #category : 'tests' }
AXPLCommandsTest >> testDesCommandesGenereesPourChaqueDescription [
	"« créer des commandes avec les descriptions » (create commands from the descriptions)"
	| nom commands |
	nom := app psiEngine readDescription: 'Nom'.
	commands := AXPLFieldCommand commandsFor: nom.
	self
		assert: (commands collect: [ :each | each class ]) asArray
		equals: { AXPLExplainFieldCommand. AXPLRelabelFieldCommand. AXPLChangeLevelFieldCommand.
			AXPLToggleRequiredFieldCommand. AXPLEditExplanationFieldCommand. AXPLReviewExplanationFieldCommand.
			AXPLMoveUpFieldCommand. AXPLMoveDownFieldCommand. AXPLHideFieldCommand. AXPLRemoveFieldCommand }.
	self assert: (commands allSatisfy: [ :each | each field == nom ]).
	self assert: (commands allSatisfy: [ :each | each isKindOf: CmCommand ]).
]

{ #category : 'tests' }
AXPLCommandsTest >> testLaBarreDeMenusEstConstruiteParSpecDepuisLesCommandes [
	"« et créer des menus avec les commandes (Spec fait déjà cela) » (and create menus from the commands; Spec already does this)"
	app levelDropList selectItem: #expert.
	self assert: (self namesIn: self menu) equals: #( 'Fichier' 'Champs' 'Ψ' 'Aide' ).
	self assert: (app menuBar isKindOf: SpMenuBarPresenter).
	self
		assert: (app menuBar menuGroups first menuItems collect: [ :each | each name ]) asArray
		equals: #( 'Fichier' 'Champs' 'Ψ' 'Aide' ).
]

{ #category : 'tests' }
AXPLCommandsTest >> testLeMenuChampsSuitLesChampsAffiches [
	"One submenu per displayed field: it follows the level and the context."
	#( #simple #expert ) do: [ :lvl |
		app levelDropList selectItem: lvl.
		self
			assert: (self namesIn: self menu / 'Champs')
			equals: (((AXPLFramework for: client) visibleFieldsAt: lvl) collect: [ :d | d label ]) asArray ].
	self
		assert: (self namesIn: self menu / 'Champs' / 'Nom')
		equals: #( 'Pourquoi ce champ ?' 'Renommer… (Ψ)' 'Changer le niveau… (Ψ)'
			'Rendre facultatif (Ψ)' 'Modifier l''explication… (Ψ)' 'Marquer comme revu (Ψ)' 'Monter (Ψ)' 'Descendre (Ψ)' 'Masquer (Ψ)' 'Supprimer (Ψ)' ).
]

{ #category : 'tests' }
AXPLCommandsTest >> testLesCommandesPsiSeulementAuNiveauLePlusPrivilegie [
	"Outside the most privileged level, the Ψ commands are hidden (not only greyed
	out): no more Ψ menu, and only « Pourquoi ce champ ? » remains in each
	field's menu."
	#( #simple #base ) do: [ :lvl |
		app levelDropList selectItem: lvl.
		self assert: (self namesIn: self menu) equals: #( 'Fichier' 'Champs' 'Aide' ).
		self assert: (self namesIn: self menu / 'Champs' / 'Nom') equals: #( 'Pourquoi ce champ ?' ).
		self assert: (self menu / 'Champs' / 'Nom' / 'Pourquoi ce champ ?') canBeExecuted ].
	app levelDropList selectItem: #expert.
	self assert: (self namesIn: self menu) equals: #( 'Fichier' 'Champs' 'Ψ' 'Aide' ).
	self assert: (self menu / 'Champs' / 'Nom' / 'Supprimer (Ψ)') canBeExecuted.
	self assert: (app commandNamed: 'Nouveau champ…') canBeExecuted
]

{ #category : 'tests' }
AXPLCommandsTest >> testAnnulerPsiExecutableSeulementSIlYAQuelqueChoseAAnnuler [
	app levelDropList selectItem: #expert.
	self deny: (app commandNamed: 'Annuler Ψ') canBeExecuted.
	app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
	app updateInterface.
	self assert: (app commandNamed: 'Annuler Ψ') canBeExecuted.
	self assert: ((self namesIn: self menu / 'Champs') includes: 'Note interne').
]

{ #category : 'tests' }
AXPLCommandsTest >> testPourquoiCeChamp [
	| command text |
	app levelDropList selectItem: #simple.
	command := self menu / 'Champs' / 'Nom' / 'Pourquoi ce champ ?'.
	text := command innerCommand explanationText.
	self assert: (text includesSubstring: 'champ obligatoire').
	self assert: (text includesSubstring: 'Visible à partir du niveau Simple').
	self assert: (text includesSubstring: 'déclaré').
	self assert: (text includesSubstring: ((app psiEngine readDescription: 'Nom') commentFor: #simple)).
]

{ #category : 'tests' }
AXPLCommandsTest >> testReinitialiserParLaCommande [
	"Reset asks for confirmation: without agreement, nothing changes."
	app levelDropList selectItem: #base.
	[ (app commandNamed: 'Réinitialiser…') execute ] valueSupplyingAnswer: false.
	self assert: app levelDropList selectedItem equals: #base.
	[ (app commandNamed: 'Réinitialiser…') execute ] valueSupplyingAnswer: true.
	self assert: app levelDropList selectedItem isNil.
	self assert: app formPresenter isNil
]

{ #category : 'tests' }
AXPLCommandsTest >> testLeContexteDesCommandesEstLaFenetre [
	app levelDropList selectItem: #expert.
	self assert: (app commandNamed: 'Enregistrer') context identicalTo: app.
	self assert: (self menu / 'Champs' / 'Nom' / 'Supprimer (Ψ)') context identicalTo: app.
]

{ #category : 'private' }
AXPLCommandsTest >> commandNamesFor: aLabel [
	^ ((AXPLFieldCommand commandsFor: (app psiEngine readDescription: aLabel))
		collect: [ :each | each name ]) asArray
]

{ #category : 'tests - description' }
AXPLCommandsTest >> testLesCommandesDependentDeLaDescription [
	"Point 4: the generated commands depend on the field's description."
	"A choice field has « Modifier les options… »; a text field does not."
	self assert: ((self commandNamesFor: 'Sexe') includes: 'Modifier les options… (Ψ)').
	self deny: ((self commandNamesFor: 'Nom') includes: 'Modifier les options… (Ψ)').
	"Required or optional: the name follows the state of the description."
	self assert: ((self commandNamesFor: 'Nom') includes: 'Rendre facultatif (Ψ)').
	self assert: ((self commandNamesFor: 'Allergies') includes: 'Rendre obligatoire (Ψ)').
	"A check box always has a value: no required command."
	self deny: ((self commandNamesFor: 'Urgent') anySatisfy: [ :each | each beginsWith: 'Rendre' ]).
	"The common commands remain for all."
	#( 'Nom' 'Sexe' 'Urgent' 'Date d''Admission' ) do: [ :label |
		self assert: ((self commandNamesFor: label) includes: 'Pourquoi ce champ ?') ]
]

{ #category : 'tests - description' }
AXPLCommandsTest >> testRendreObligatoireParPsi [
	| engine |
	engine := app psiEngine.
	"⑧ Allergies is only visible at Expert level: required, it would block Simple
	and Base. The refusal says so; we first move it to Simple."
	self should: [ engine setRequired: true ofDescription: 'Allergies' ] raise: AXPLRefusal.
	engine setLevel: #simple ofDescription: 'Allergies'.
	engine setRequired: true ofDescription: 'Allergies'.
	self assert: (engine readDescription: 'Allergies') isRequired.
	self assert: ((app framework visibleFieldsIn: (AXPLContext level: #expert) & AXPLContext requiredOnly)
		anySatisfy: [ :d | d label = 'Allergies' ]).
	self assert: engine lastUndoableChange equals: 'Obligatoire : Allergies'.
	"Already in this state: nothing more is traced."
	engine setRequired: true ofDescription: 'Allergies'.
	self assert: engine changes size equals: 2.
	engine undoLast.
	self deny: (engine readDescription: 'Allergies') isRequired.
	"The menu command carries the new name once the field is required."
	engine setRequired: false ofDescription: 'Nom'.
	self assert: ((self commandNamesFor: 'Nom') includes: 'Rendre obligatoire (Ψ)')
]

{ #category : 'tests - description' }
AXPLCommandsTest >> testModifierLesOptionsParPsi [
	| engine |
	engine := app psiEngine.
	engine setOptions: #( 'F' 'M' ) ofDescription: 'Sexe'.
	self assert: (engine readDescription: 'Sexe') options asArray equals: #( 'F' 'M' ).
	self should: [ engine setOptions: #( 'A' ) ofDescription: 'Nom' ] raise: Error.
	self should: [ engine setOptions: #() ofDescription: 'Sexe' ] raise: Error.
	engine undoLast.
	self assert: (engine readDescription: 'Sexe') options asArray equals: #( 'Masculin' 'Féminin' 'Autre' )
]

{ #category : 'tests - description' }
AXPLCommandsTest >> testObligatoireEtOptionsRejouesDepuisUneSauvegarde [
	| autre |
	app psiEngine setLevel: #simple ofDescription: 'Allergies'.
	app psiEngine setRequired: true ofDescription: 'Allergies'.
	app psiEngine setOptions: #( 'F' 'M' ) ofDescription: 'Sexe'.
	autre := AXPLFramework for: ClientHopital new.
	autre psiEngine replayChanges: app psiEngine changes.
	self assert: (autre psiEngine readDescription: 'Allergies') isRequired.
	self assert: (autre psiEngine readDescription: 'Sexe') options asArray equals: #( 'F' 'M' ).
	self assert: autre psiEngine canUndo
]

{ #category : 'tests - clic droit' }
AXPLCommandsTest >> testClicDroitSurChaqueChampAvecSesCommandes [
	"Point 1: Spec builds the right-click menu of each field with the commands
	generated from its description (actions:)."
	| actions |
	app levelDropList selectItem: #expert.
	app framework visibleFieldsIn: app currentContext.
	(app framework visibleFieldsIn: app currentContext) do: [ :description |
		actions := app fieldActionsAt: description label.
		self assert: actions notNil.
		self
			assert: (self namesIn: actions)
			equals: (self commandNamesFor: description label).
		self assert: ((app formPresenter widgetFor: description label) actions) notNil ].
	self
		assert: ((app fieldActionsAt: 'Nom') / 'Supprimer (Ψ)') context
		identicalTo: app.
	self assert: ((app fieldActionsAt: 'Nom') / 'Supprimer (Ψ)') canBeExecuted.
	"The right-click menu really is a Spec menu built from these commands."
	self assert: ((app fieldActionsAt: 'Nom') asMenuPresenter isKindOf: SpMenuPresenter)
]

{ #category : 'tests - clic droit' }
AXPLCommandsTest >> testClicDroitSuitLeNiveau [
	app levelDropList selectItem: #simple.
	self assert: (self namesIn: (app fieldActionsAt: 'Nom')) equals: #( 'Pourquoi ce champ ?' ).
	self assert: ((app fieldActionsAt: 'Nom') / 'Pourquoi ce champ ?') canBeExecuted.
	self assert: (app fieldActionsAt: 'Allergies') isNil.
	app levelDropList selectItem: #expert.
	self assert: ((app fieldActionsAt: 'Nom') / 'Supprimer (Ψ)') canBeExecuted
]

{ #category : 'tests - menus' }
AXPLCommandsTest >> testUneSeuleLigneSansBarreDOutils [
	"All actions are in the menus: no more toolbar, hence no more duplicates. The
	level list is on the menu line."
	self deny: (AXPLFormApp includesSelector: #toolBar).
	self deny: (AXPLFormApp includesSelector: #refreshToolBar).
	self assert: (app levelDropList display value: #expert) equals: 'Niveau : Expert'.
	app levelDropList selectItem: #base.
	self assert: (app windowTitle endsWith: '· Base')
]

{ #category : 'tests - menus' }
AXPLCommandsTest >> testLeMenuFichier [
	"Fichier: Ouvrir…, Enregistrer, Enregistrer sous… | Réinitialiser… | Fermer;
	each part separated by a line."
	| fichier |
	app levelDropList selectItem: #simple.
	fichier := self menu / 'Fichier'.
	self
		assert: (fichier entries collect: [ :part | self namesIn: part ]) asArray
		equals: #( #( 'Ouvrir…' 'Enregistrer' 'Enregistrer sous…' ) #( 'Réinitialiser…' ) #( 'Fermer' ) ).
	self assert: (fichier entries allSatisfy: [ :part | part displayStrategy isKindOf: CmUIDisplayAsGroup ]).
	"In the menu bar, Spec makes three parts of it, separated by a line."
	self
		assert: (((app menuBar menuGroups first menuItems detect: [ :each | each name = 'Fichier' ])
			subMenu menuGroups) collect: [ :each | each menuItems size ]) asArray
		equals: #( 3 1 1 )
]

{ #category : 'tests - menus' }
AXPLCommandsTest >> testLesMenusPsiEtAide [
	app levelDropList selectItem: #expert.
	self
		assert: ((self menu / 'Ψ') entries collect: [ :part | self namesIn: part ]) asArray
		equals: #( #( 'Nouveau champ…' ) #( 'Afficher un champ masqué…' ) #( 'Annuler Ψ' 'Trace Ψ…' ) ).
	self assert: (self namesIn: self menu / 'Aide') equals: #( 'Guide d''utilisation' 'À propos d''AXΨL' ).
	self assert: (app commandNamed: 'Guide d''utilisation') shortcutKey equals: KeyboardKey F1 asKeyCombination.
	self assert: (app guideText includesSubstring: 'Annuler Ψ (Shift+Ctrl+U)').
	self assert: (app aboutText includesSubstring: 'Framework {A, X, Ψ, L}')
]

{ #category : 'tests - menus' }
AXPLCommandsTest >> testLeGuideSOuvreDansUneFenetre [
	| window |
	window := app openGuide.
	[ self assert: window title equals: 'AXΨL - Guide d''utilisation'.
	self assert: (window presenter text includesSubstring: 'Choisir un niveau') ]
		ensure: [ window close ]
]

{ #category : 'tests - menus' }
AXPLCommandsTest >> testEnregistrerNeRedemandePasLeNom [
	"Save writes into the open record; only « Enregistrer sous… » asks for a name."
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	app levelDropList selectItem: #simple.
	client nom: 'Dupont'; prenom: 'Jean'; age: 40.
	[ app save ] valueSupplyingAnswer: 'patient1'.
	self assert: app dossierNames equals: #( 'patient1' ).
	client nom: 'Durand'.
	"The « Enregistré » message also goes through ProvideAnswerNotification: only a
	name request makes the test fail."
	[ app save ] on: ProvideAnswerNotification do: [ :n |
		(n messageText asString includesSubstring: 'sous le nom') ifTrue: [ self fail: 'Enregistrer a redemandé le nom' ].
		n resume: nil ].
	self assert: ((app dossiersDirectory / 'patient1.ston') contents includesSubstring: 'Durand').
	[ app saveAs ] valueSupplyingAnswer: 'patient2'.
	self assert: app dossierNames asSet equals: #( 'patient1' 'patient2' ) asSet.
	self assert: (app windowTitle endsWith: '- patient2')
]

{ #category : 'tests - raccourcis' }
AXPLCommandsTest >> testRaccourcisClavierDesCommandes [
	"Point 3: each main command has a shortcut, which Spec shows in the menus and
	installs in the window (actions:)."
	| keys |
	app levelDropList selectItem: #expert.
	self assert: (app commandNamed: 'Ouvrir…') shortcutKey equals: $o meta shift.
	self assert: (app commandNamed: 'Enregistrer') shortcutKey equals: $s meta shift.
	self assert: (app commandNamed: 'Nouveau champ…') shortcutKey equals: $n meta shift.
	self assert: (app commandNamed: 'Annuler Ψ') shortcutKey equals: $u meta shift.
	self assert: (app commandNamed: 'Trace Ψ…') shortcutKey equals: $t meta shift.
	self assert: ((app fieldActionsAt: 'Nom') / 'Pourquoi ce champ ?') shortcutKey equals: $p meta shift.
	keys := app windowActionsGroup asKMCategory allEntries keymaps collect: [ :each | each shortcut ].
	#( $o $s $n $u $t ) do: [ :char | self assert: (keys includes: char meta shift) ].
	self assert: (keys includes: KeyboardKey F1 asKeyCombination).
	"Two commands never have the same shortcut."
	self assert: keys asSet size equals: keys size.
	"None takes a shortcut of Pharo's text fields (copy, redo typing, accept…): it
	would not work in a field."
	(KMRepository default categories
		detect: [ :each | each name = #RubTextEditor ]
		ifNone: [ nil ]) ifNotNil: [ :textCategory |
			| textKeys |
			textKeys := textCategory allEntries keymaps collect: [ :each | each shortcut ].
			keys do: [ :key | self deny: (textKeys includes: key) ] ]
]

{ #category : 'tests - raccourcis' }
AXPLCommandsTest >> testLesRaccourcisSontInstallesDansLaFenetre [
	"The open window carries the shortcuts of the Fichier, Ψ and Aide commands."
	| window keys |
	window := app open.
	[ keys := window adapter widget kmDispatcher directKeymaps allEntries keymaps
		collect: [ :each | each shortcut ].
	  #( $o $s $n $u $t ) do: [ :char | self assert: (keys includes: char meta shift) ] ]
		ensure: [ window close ]
]


{ #category : 'tests' }
AXPLCommandsTest >> testLeMenuChampsSansNiveauAUneEntreeGrisee [
	"Without a level, Champs has a single greyed entry, which says to choose a
	level; it disappears as soon as a level is chosen."
	| champs |
	champs := self menu / 'Champs'.
	self assert: champs entries size equals: 1.
	self assert: (champs entries first name includesSubstring: 'choisissez d''abord un niveau').
	self deny: champs entries first canBeExecuted.
	app levelDropList selectItem: #simple.
	champs := self menu / 'Champs'.
	self assert: (champs entries allSatisfy: [ :each | each respondsTo: #entries ]).
	self assert: (self namesIn: champs) equals: (app displayedFields collect: [ :each | each label ]) asArray.
]

{ #category : 'tests' }
AXPLCommandsTest >> testCliquerSurChampsSansNiveauNePlantePas [
	"Regression: in a real window, opening the Champs menu before choosing a level
	raised SubscriptOutOfBounds (empty menu)."
	| window champs |
	window := app open.
	[ champs := window adapter widget allMorphs
		detect: [ :m | (m isKindOf: MenuItemMorph) and: [ m contents asString = 'Champs' ] ].
	self assert: champs subMenu submorphs size equals: 1.
	self deny: champs subMenu submorphs first isEnabled.
	self shouldnt: [
		champs select: (MouseButtonEvent new
			setType: #mouseDown position: champs center which: 4 buttons: 4
			hand: self currentWorld activeHand stamp: 0).
		self currentWorld doOneCycle ] raise: Error ]
		ensure: [ champs ifNotNil: [ champs subMenu delete ]. window close ]
]
