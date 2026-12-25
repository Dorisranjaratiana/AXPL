"
Tests des commandes et des menus : des commandes Commander2 générées
depuis les descriptions, et la barre de menus que Spec construit avec
elles dans la fenêtre AXPLFormApp. Aucun dialogue n'est ouvert : on
vérifie quelles commandes existent, quand elles sont exécutables, et ce
qu'elles produisent.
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
	"Les dossiers et la personnalisation restent en mémoire : ceux de
	l'image ne comptent pas."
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
	"« créer des commandes avec les descriptions »"
	| nom commands |
	nom := app psiEngine readDescription: 'Nom'.
	commands := AXPLFieldCommand commandsFor: nom.
	self
		assert: (commands collect: [ :each | each class ]) asArray
		equals: { AXPLExplainFieldCommand. AXPLRelabelFieldCommand. AXPLChangeLevelFieldCommand.
			AXPLToggleRequiredFieldCommand. AXPLEditExplanationFieldCommand.
			AXPLMoveUpFieldCommand. AXPLMoveDownFieldCommand. AXPLHideFieldCommand. AXPLRemoveFieldCommand }.
	self assert: (commands allSatisfy: [ :each | each field == nom ]).
	self assert: (commands allSatisfy: [ :each | each isKindOf: CmCommand ]).
]

{ #category : 'tests' }
AXPLCommandsTest >> testLaBarreDeMenusEstConstruiteParSpecDepuisLesCommandes [
	"« et créer des menus avec les commandes (Spec fait déjà cela) »"
	app levelDropList selectItem: #expert.
	self assert: (self namesIn: self menu) equals: #( 'Fichier' 'Champs' 'Ψ' 'Aide' ).
	self assert: (app menuBar isKindOf: SpMenuBarPresenter).
	self
		assert: (app menuBar menuGroups first menuItems collect: [ :each | each name ]) asArray
		equals: #( 'Fichier' 'Champs' 'Ψ' 'Aide' ).
]

{ #category : 'tests' }
AXPLCommandsTest >> testLeMenuChampsSuitLesChampsAffiches [
	"Un sous-menu par champ affiché : il suit le niveau et le contexte."
	#( #simple #expert ) do: [ :lvl |
		app levelDropList selectItem: lvl.
		self
			assert: (self namesIn: self menu / 'Champs')
			equals: (((AXPLFramework for: client) visibleFieldsAt: lvl) collect: [ :d | d label ]) asArray ].
	self
		assert: (self namesIn: self menu / 'Champs' / 'Nom')
		equals: #( 'Pourquoi ce champ ?' 'Renommer… (Ψ)' 'Changer le niveau… (Ψ)'
			'Rendre facultatif (Ψ)' 'Modifier l''explication… (Ψ)' 'Monter (Ψ)' 'Descendre (Ψ)' 'Masquer (Ψ)' 'Supprimer (Ψ)' ).
]

{ #category : 'tests' }
AXPLCommandsTest >> testLesCommandesPsiSeulementAuNiveauLePlusPrivilegie [
	"Hors du niveau le plus privilégié, les commandes Ψ sont cachées (pas
	seulement grisées) : plus de menu Ψ, et seul « Pourquoi ce champ ? »
	reste dans le menu de chaque champ."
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
	"Réinitialiser demande confirmation : sans accord, rien ne change."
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
	"Point 4 : les commandes générées dépendent de la description du champ."
	"Un champ à choix a « Modifier les options… » ; un texte ne l'a pas."
	self assert: ((self commandNamesFor: 'Sexe') includes: 'Modifier les options… (Ψ)').
	self deny: ((self commandNamesFor: 'Nom') includes: 'Modifier les options… (Ψ)').
	"Obligatoire ou facultatif : le nom suit l'état de la description."
	self assert: ((self commandNamesFor: 'Nom') includes: 'Rendre facultatif (Ψ)').
	self assert: ((self commandNamesFor: 'Allergies') includes: 'Rendre obligatoire (Ψ)').
	"Une case à cocher a toujours une valeur : pas de commande obligatoire."
	self deny: ((self commandNamesFor: 'Urgent') anySatisfy: [ :each | each beginsWith: 'Rendre' ]).
	"Les commandes communes restent pour tous."
	#( 'Nom' 'Sexe' 'Urgent' 'Date d''Admission' ) do: [ :label |
		self assert: ((self commandNamesFor: label) includes: 'Pourquoi ce champ ?') ]
]

{ #category : 'tests - description' }
AXPLCommandsTest >> testRendreObligatoireParPsi [
	| engine |
	engine := app psiEngine.
	"⑧ Allergies n'est visible qu'au niveau Expert : obligatoire, il
	bloquerait Simple et Base. Le refus le dit ; on le passe d'abord en Simple."
	self should: [ engine setRequired: true ofDescription: 'Allergies' ] raise: AXPLRefusal.
	engine setLevel: #simple ofDescription: 'Allergies'.
	engine setRequired: true ofDescription: 'Allergies'.
	self assert: (engine readDescription: 'Allergies') isRequired.
	self assert: ((app framework visibleFieldsIn: (AXPLContext level: #expert) & AXPLContext requiredOnly)
		anySatisfy: [ :d | d label = 'Allergies' ]).
	self assert: engine lastUndoableChange equals: 'Obligatoire : Allergies'.
	"Déjà dans cet état : rien de plus n'est tracé."
	engine setRequired: true ofDescription: 'Allergies'.
	self assert: engine changes size equals: 2.
	engine undoLast.
	self deny: (engine readDescription: 'Allergies') isRequired.
	"La commande du menu porte le nouveau nom une fois le champ obligatoire."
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
	"Point 1 : Spec construit le menu du clic droit de chaque champ avec
	les commandes générées depuis sa description (actions:)."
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
	"Le menu du clic droit est bien un menu Spec construit depuis ces commandes."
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
	"Toutes les actions sont dans les menus : plus de barre d'outils, donc
	plus de doublons. La liste des niveaux est sur la ligne des menus."
	self deny: (AXPLFormApp includesSelector: #toolBar).
	self deny: (AXPLFormApp includesSelector: #refreshToolBar).
	self assert: (app levelDropList display value: #expert) equals: 'Niveau : Expert'.
	app levelDropList selectItem: #base.
	self assert: (app windowTitle endsWith: '· Base')
]

{ #category : 'tests - menus' }
AXPLCommandsTest >> testLeMenuFichier [
	"Fichier : Ouvrir…, Enregistrer, Enregistrer sous… | Réinitialiser… |
	Fermer — chaque partie séparée par un trait."
	| fichier |
	app levelDropList selectItem: #simple.
	fichier := self menu / 'Fichier'.
	self
		assert: (fichier entries collect: [ :part | self namesIn: part ]) asArray
		equals: #( #( 'Ouvrir…' 'Enregistrer' 'Enregistrer sous…' ) #( 'Réinitialiser…' ) #( 'Fermer' ) ).
	self assert: (fichier entries allSatisfy: [ :part | part displayStrategy isKindOf: CmUIDisplayAsGroup ]).
	"Dans la barre de menus, Spec en fait trois parties séparées par un trait."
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
	[ self assert: window title equals: 'AXΨL — Guide d''utilisation'.
	self assert: (window presenter text includesSubstring: 'Choisir un niveau') ]
		ensure: [ window close ]
]

{ #category : 'tests - menus' }
AXPLCommandsTest >> testEnregistrerNeRedemandePasLeNom [
	"Enregistrer écrit dans le dossier ouvert ; seul Enregistrer sous…
	demande un nom."
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	app levelDropList selectItem: #simple.
	client nom: 'Dupont'; prenom: 'Jean'; age: 40.
	[ app save ] valueSupplyingAnswer: 'patient1'.
	self assert: app dossierNames equals: #( 'patient1' ).
	client nom: 'Durand'.
	"Le message « Enregistré » passe aussi par ProvideAnswerNotification :
	seule une demande de nom fait échouer le test."
	[ app save ] on: ProvideAnswerNotification do: [ :n |
		(n messageText asString includesSubstring: 'sous le nom') ifTrue: [ self fail: 'Enregistrer a redemandé le nom' ].
		n resume: nil ].
	self assert: ((app dossiersDirectory / 'patient1.ston') contents includesSubstring: 'Durand').
	[ app saveAs ] valueSupplyingAnswer: 'patient2'.
	self assert: app dossierNames asSet equals: #( 'patient1' 'patient2' ) asSet.
	self assert: (app windowTitle endsWith: '— patient2')
]

{ #category : 'tests - raccourcis' }
AXPLCommandsTest >> testRaccourcisClavierDesCommandes [
	"Point 3 : chaque commande principale a un raccourci, que Spec montre
	dans les menus et installe dans la fenêtre (actions:)."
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
	"Deux commandes n'ont jamais le même raccourci."
	self assert: keys asSet size equals: keys size.
	"Aucun ne prend un raccourci des champs de texte de Pharo (copier,
	refaire la frappe, accepter…) : il ne marcherait pas dans un champ."
	(KMRepository default categories
		detect: [ :each | each name = #RubTextEditor ]
		ifNone: [ nil ]) ifNotNil: [ :textCategory |
			| textKeys |
			textKeys := textCategory allEntries keymaps collect: [ :each | each shortcut ].
			keys do: [ :key | self deny: (textKeys includes: key) ] ]
]

{ #category : 'tests - raccourcis' }
AXPLCommandsTest >> testLesRaccourcisSontInstallesDansLaFenetre [
	"La fenêtre ouverte porte les raccourcis des commandes Fichier, Ψ et Aide."
	| window keys |
	window := app open.
	[ keys := window adapter widget kmDispatcher directKeymaps allEntries keymaps
		collect: [ :each | each shortcut ].
	  #( $o $s $n $u $t ) do: [ :char | self assert: (keys includes: char meta shift) ] ]
		ensure: [ window close ]
]


{ #category : 'tests' }
AXPLCommandsTest >> testLeMenuChampsSansNiveauAUneEntreeGrisee [
	"Sans niveau, Champs n'a qu'une entrée, grisée, qui dit de choisir un
	niveau ; elle disparaît dès qu'un niveau est choisi."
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
	"Régression : dans une vraie fenêtre, ouvrir le menu Champs avant
	d'avoir choisi un niveau levait SubscriptOutOfBounds (menu vide)."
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
