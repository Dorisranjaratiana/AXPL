"
Tests de la fenêtre AXPLFormApp sans l'ouvrir. Couvre ce qui n'avait
aucun test jusqu'ici et où se cachaient de vrais plantages (parsing des
options d'un champ Choix créé par Ψ) : rendu par niveau, accès Ψ réservé
au niveau le plus privilégié, Annuler, validation à l'enregistrement,
explication des champs masqués. Les dialogues (UIManager) ne sont pas
testés ; la logique qu'ils utilisent en est extraite et testée ici.
"
Class {
	#name : 'AXPLFormAppTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'app'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLFormAppTest >> setUp [
    super setUp.
    client := ClientHopital new.
    app := AXPLFormApp new.
    app targetObject: client.
    "Les dossiers et la personnalisation restent en mémoire : ceux de
    l'image ne comptent pas."
    app dossiersDirectory: FileSystem memory / 'dossiers'.
]

{ #category : 'tests' }
AXPLFormAppTest >> testRenduParNiveau [
    "Un élément par champ visible, plus un bouton groupé s'il reste des
    champs masqués ; Ψ et la trace seulement au niveau le plus privilégié."
    | framework |
    framework := AXPLFramework for: client.
    AXPLFormBuilder levels do: [ :lvl |
        | visible hidden |
        app levelDropList selectItem: lvl.
        app updateInterface.
        visible := framework visibleFieldsAt: lvl.
        hidden := framework hiddenFieldsAt: lvl.
        self
            assert: app displayedRowCount
            equals: visible size + (hidden isEmpty ifTrue: [ 0 ] ifFalse: [ 1 ]).
        self
            assert: (app commandNamed: 'Nouveau champ…') notNil
            equals: lvl = AXPLFormBuilder mostPrivilegedLevel ].
]

{ #category : 'tests' }
AXPLFormAppTest >> testAnnulerRepartDUnObjetEtDUnMoteurNeufs [
    | ancienMeta |
    client nom: 'Ranjaratiana'.
    ancienMeta := app metaContainer.
    app psiEngine createField: 'Note interne' type: SRStringDescription level: #expert.
    app resetInterface.
    self deny: app targetObject == client.
    self assert: app targetObject nom equals: ''.
    self deny: app metaContainer == ancienMeta.
    self assert: (app psiEngine readDescription: 'Note interne') isNil.
]

{ #category : 'tests' }
AXPLFormAppTest >> testChampsInvalidesAvantEnregistrement [
    client age: -5.
    self assert: (app invalidFields anySatisfy: [ :d | d label = 'Âge' ]).
    client age: 30.
    self deny: (app invalidFields anySatisfy: [ :d | d label = 'Âge' ]).
]

{ #category : 'tests' }
AXPLFormAppTest >> testParseOptionsDUnChampChoix [
    "Régression : utilisait tokenize:/trimSeparators, absents de Pharo 13
    — créer un champ Choix depuis le menu Ψ plantait."
    self assert: (app parseOptions: ' A, B ,AB,  O ') equals: #('A' 'B' 'AB' 'O').
    self assert: (app parseOptions: 'A, , B') equals: #('A' 'B').
]

{ #category : 'tests' }
AXPLFormAppTest >> testExplicationDesChampsMasquesDonneLeNiveauRequis [
    "② Dire pourquoi un champ est masqué = dire quel niveau le débloque."
    | hidden text |
    app levelDropList selectItem: #simple.
    hidden := (AXPLFramework for: client) hiddenFieldsAt: #simple.
    text := app hiddenFieldsExplanationText: hidden.
    self assert: (text includesSubstring: 'Allergies — visible à partir du niveau Expert').
    self assert: (text includesSubstring: 'Médecin Référent — visible à partir du niveau Base').
]

{ #category : 'tests' }
AXPLFormAppTest >> testHauteurSouhaiteeSuitLeNombreDeChamps [
    "Estimation, avant la mesure sur la fenêtre ouverte : une ligne tous
    les rowPitch pixels, le bouton des champs masqués, le reste de la
    fenêtre."
    self assert: (app desiredHeightFor: 5 hiddenButtonShown: true)
        < (app desiredHeightFor: 11 hiddenButtonShown: true).
    self
        assert: (app desiredHeightFor: 5 hiddenButtonShown: true)
        equals: 5 * AXPLFormApp rowPitch - AXPLFormApp rowSpacing + AXPLFormApp hiddenButtonHeight + AXPLFormApp windowChromeHeight.
    self assert: (app desiredHeightFor: 0 hiddenButtonShown: false) equals: 300.
]

{ #category : 'tests' }
AXPLFormAppTest >> testLesMenusGardentLeurHauteurDansUneGrandeFenetre [
	"Régression : dans une fenêtre plus haute que prévu (agrandie à la
	main), la place en trop allait autour de la barre de menus — une
	grande bande vide au-dessus et au-dessous des menus."
	| window |
	window := app open.
	[ app levelDropList selectItem: #expert.
	window resize: 600 @ 1200.
	self currentWorld doOneCycle.
	self assert: app menuBar adapter widget height <= 28.
	self assert: app statusLabel adapter widget top - app menuBar adapter widget bottom < 20 ]
		ensure: [ window close ]
]

{ #category : 'tests' }
AXPLFormAppTest >> testFenetreJamaisPlusHauteQueLEcran [
    "Régression : en Expert, le bas de la fenêtre passait sous le bord de
    l'écran."
    app currentWorld ifNotNil: [ :world |
        self assert: app maxWindowHeight < world height ].
]

{ #category : 'tests' }
AXPLFormAppTest >> testLaFenetreOuverteSAdapteAuNiveau [
    "La hauteur des lignes dépend de l'ordinateur : la fenêtre est
    ajustée sur le formulaire MESURÉ. À chaque niveau, il reste une marge
    d'environ 16 pixels sous le dernier élément (dernier champ ou bouton
    des champs masqués), ni plus, ni moins, et rien n'est coupé."
    | window worldExtent |
    worldExtent := self currentWorld extent.
    self currentWorld extent: (worldExtent max: 1600 @ 1000).
    window := app open.
    [ AXPLFormBuilder levels do: [ :lvl |
            | last margin |
            app levelDropList selectItem: lvl.
            self currentWorld doOneCycle.
            last := app formContainer layout presenters last adapter widget bounds bottom
                max: app formPresenter layout presenters last adapter widget bounds bottom.
            margin := window adapter widget bounds bottom - last.
            self
                assert: (margin between: 8 and: 24)
                description: lvl asString , ' : marge sous le dernier élément ' , margin printString ] ]
        ensure: [
            window close.
            self currentWorld extent: worldExtent ]
]

{ #category : 'tests' }
AXPLFormAppTest >> testEtatInitialNeutre [
    "À l'ouverture : aucun niveau choisi, aucun formulaire ; en haut,
    seule l'icône Ouvrir est active."
    self assert: app levelDropList selectedItem isNil.
    self assert: app formContainer layout presenters isEmpty.
    self assert: app bodyContainer layout presenters last label equals: AXPLFormApp neutralMessage.
    self assert: (app commandNamed: 'Ouvrir…') canBeExecuted.
    self deny: (app commandNamed: 'Enregistrer') canBeExecuted.
]

{ #category : 'tests' }
AXPLFormAppTest >> testChoisirUnNiveauAfficheDirectementLeFormulaire [
    "Plus de bouton Rafraîchir : la sélection suffit."
    app levelDropList selectItem: #base.
    self
        assert: app displayedRowCount
        equals: ((AXPLFramework for: client) visibleFieldsAt: #base) size + 1.
    self assert: (app commandNamed: 'Enregistrer') canBeExecuted.
]

{ #category : 'tests' }
AXPLFormAppTest >> testAnnulerDepuisExpertRevientALEcranNeutre [
    "Régression : depuis Base/Expert, Annuler remettait la liste sur Simple,
    ce qui relançait le rendu de Simple dans une fenêtre réduite."
    app levelDropList selectItem: #expert.
    app resetInterface.
    self assert: app levelDropList selectedItem isNil.
    self assert: app formContainer layout presenters isEmpty.
    self assert: app bodyContainer layout presenters last label equals: AXPLFormApp neutralMessage.
]

{ #category : 'tests' }
AXPLFormAppTest >> testRevenirDExpertASimpleRepartDUnFormulaireNeuf [
    "Régression : le conteneur du formulaire était réutilisé d'un niveau
    à l'autre ; son widget gardait la taille du formulaire Expert, et
    Simple s'affichait avec des barres de défilement inutiles."
    | conteneurExpert |
    app levelDropList selectItem: #expert.
    conteneurExpert := app formContainer.
    app levelDropList selectItem: #simple.
    self deny: app formContainer == conteneurExpert.
    self
        assert: app displayedRowCount
        equals: ((AXPLFramework for: client) visibleFieldsAt: #simple) size + 1.
]

{ #category : 'tests' }
AXPLFormAppTest >> testZoneDefilanteSeulementSiLeFormulaireDepasseLEcran [
    "Sans défilement nécessaire, le formulaire est posé directement : la
    zone défilante de Morphic affichait sinon une barre verticale même
    quand tout tenait."
    self assert: ((app formBodyLayoutScrollable: false) presenters includes: app formContainer).
    self deny: ((app formBodyLayoutScrollable: true) presenters includes: app formContainer).
]

{ #category : 'tests' }
AXPLFormAppTest >> testSaisieRefuseeBloqueLEnregistrement [
    "L'écran ne doit pas pouvoir être enregistré tant qu'il affiche une
    valeur que l'objet n'a pas."
    | ageInput |
    app levelDropList selectItem: #simple.
    ageInput := app formPresenter widgetFor: 'Âge'.
    ageInput number: -5.
    self assert: (app pendingErrors includesKey: 'Âge').
    self assert: (app statusLabel label includesSubstring: '⚠').
    ageInput number: 30.
    self assert: app pendingErrors isEmpty.
    self assert: app statusLabel label isEmpty.
]

{ #category : 'tests' }
AXPLFormAppTest >> testCiblesDExplication [
    "Ψ → Modifier → l'explication : un niveau précis, ou tous à la fois."
    self
        assert: app explanationTargets
        equals: (AXPLFormBuilder levels collect: [ :each | each asString ]) asArray , #( 'Tous les niveaux' ).
]

{ #category : 'tests' }
AXPLFormAppTest >> testModifierLExplicationDUnNiveauDepuisLaFenetre [
    | desc simpleAvant expert |
    desc := app psiEngine readDescription: 'Nom'.
    simpleAvant := desc commentFor: #simple.
    expert := AXPLFormBuilder levels indexOf: #expert.
    self assert: (app currentExplanationOf: 'Nom' forTarget: expert) equals: (desc commentFor: #expert).
    app applyExplanation: 'Nom de naissance.' to: 'Nom' forTarget: expert.
    self assert: (desc commentFor: #expert) equals: 'Nom de naissance.'.
    self assert: (desc commentFor: #simple) equals: simpleAvant.
    self assert: (app psiEngine traceLog last value includesSubstring: 'Explication').
]

{ #category : 'tests' }
AXPLFormAppTest >> testModifierLExplicationPourTousLesNiveauxDepuisLaFenetre [
    | desc tous |
    desc := app psiEngine readDescription: 'Nom'.
    tous := app explanationTargets size.
    self assert: (app currentExplanationOf: 'Nom' forTarget: tous) equals: (desc commentFor: desc level).
    app applyExplanation: 'Nom de famille.' to: 'Nom' forTarget: tous.
    AXPLFormBuilder levels do: [ :lvl |
        self assert: (desc commentFor: lvl) equals: 'Nom de famille.' ].
]

{ #category : 'tests' }
AXPLFormAppTest >> testAnnulerLaDerniereModificationPsiDepuisLaFenetre [
    "↶ Le formulaire est redessiné : le champ créé par Ψ disparaît."
    | attendu annule |
    app levelDropList selectItem: #expert.
    attendu := app displayedRowCount.
    app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
    app updateInterface.
    self assert: app displayedRowCount equals: attendu + 1.
    annule := app undoLastPsiChange.
    self assert: annule equals: 'Création : Note interne'.
    self assert: app displayedRowCount equals: attendu.
]

{ #category : 'tests - dossiers' }
AXPLFormAppTest >> testEnregistrerPuisOuvrirUnDossier [
    app dossiersDirectory: FileSystem memory / 'dossiers'.
    client nom: 'Ranjaratiana'.
    app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
    app saveDossierAs: 'patient1'.
    self assert: app dossierNames equals: #('patient1').
    app resetInterface.
    self assert: app targetObject nom equals: ''.
    app levelDropList selectItem: #simple.
    app openDossier: 'patient1'.
    self assert: app targetObject nom equals: 'Ranjaratiana'.
    self assert: (app psiEngine readDescription: 'Note interne') notNil.
    self assert: app currentDossierName equals: 'patient1'.
    "Le formulaire du niveau courant est redessiné avec le champ Ψ."
    self
        assert: app displayedRowCount
        equals: (app framework visibleFieldsAt: #simple) size + 1.
    self assert: (app windowTitle includesSubstring: 'patient1').
    self assert: (app windowTitle includesSubstring: 'Simple').
]

{ #category : 'tests - dossiers' }
AXPLFormAppTest >> testLesChoixSontEnregistresEtRouvertsDansUneVraieFenetre [
	"Régression : dans une fenêtre ouverte, chaque nouveau dessin du
	formulaire effaçait les champs à choix (Spec vide la liste à la
	construction de son widget, et nil était écrit dans l'objet) : les
	choix n'étaient pas dans le STON, ou disparaissaient à l'ouverture."
	| window sexe |
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	window := app open.
	[ app levelDropList selectItem: #expert.
	(app formPresenter widgetFor: 'Sexe') selectItem: 'Autre'.
	(app formPresenter widgetFor: 'Statut de Sortie') selectItem: 'Transfert'.
	"Changer de niveau redessine le formulaire : le choix reste."
	app levelDropList selectItem: #base.
	self assert: client sexe equals: 'Autre'.
	self assert: (app formPresenter widgetFor: 'Sexe') selectedItem equals: 'Autre'.
	app levelDropList selectItem: #expert.
	self assert: (app framework savedValues at: 'Statut de Sortie') equals: 'Transfert'.
	app saveDossierAs: 'choix'.
	app resetInterface.
	app levelDropList selectItem: #expert.
	app openDossier: 'choix'.
	sexe := app framework psiEngine readDescription: 'Sexe'.
	self assert: (sexe read: app targetObject) equals: 'Autre'.
	self assert: (app formPresenter widgetFor: 'Sexe') selectedItem equals: 'Autre'.
	self assert: (app formPresenter widgetFor: 'Statut de Sortie') selectedItem equals: 'Transfert' ]
		ensure: [ window close ]
]

{ #category : 'tests - dossiers' }
AXPLFormAppTest >> testUnChampAChoixSansValeurResteVide [
	"Sans valeur, la liste ne choisit rien d'office (pas de premier choix
	écrit dans l'objet à l'ouverture de la fenêtre)."
	| window |
	window := app open.
	[ app levelDropList selectItem: #expert.
	self assert: (app formPresenter widgetFor: 'Sexe') selectedItem isNil.
	self assert: client sexe isNil ]
		ensure: [ window close ]
]

{ #category : 'tests - dossiers' }
AXPLFormAppTest >> testOuvrirSansNiveauResteSurLEcranNeutre [
    app dossiersDirectory: FileSystem memory / 'dossiers'.
    app saveDossierAs: 'vide'.
    app openDossier: 'vide'.
    self assert: app levelDropList selectedItem isNil.
    self assert: app formContainer layout presenters isEmpty.
    self assert: (app statusLabel label includesSubstring: 'vide').
]

{ #category : 'tests - dossiers' }
AXPLFormAppTest >> testNomDeDossierInvalideRefuse [
    "Un nom de dossier n'est jamais un chemin."
    app dossiersDirectory: FileSystem memory / 'dossiers'.
    self should: [ app saveDossierAs: '../ailleurs' ] raise: Error.
    self should: [ app saveDossierAs: '   ' ] raise: Error.
    self assert: app dossierNames isEmpty.
]

{ #category : 'tests' }
AXPLFormAppTest >> testLeFormulaireEstDessineParSpecForm [
	"Le formulaire de la fenêtre est un SFContainerPresenter de Spec-Form
	(pharo-spec/Spec-Form), alimenté par AXΨL au niveau choisi."
	app levelDropList selectItem: #base.
	self assert: (app formPresenter isKindOf: SFContainerPresenter).
	self assert: app formPresenter level equals: #base.
	self assert: (app formContainer layout presenters includes: app formPresenter).
	app resetInterface.
	self assert: app formPresenter isNil.
]

{ #category : 'tests' }
AXPLFormAppTest >> testLeFormulaireAfficheToutesSesLignes [
	"Régression, constatée dans une vraie image : le formulaire Spec-Form,
	ajouté sans hauteur, n'avait à l'écran que la hauteur d'une ligne —
	seul « Nom » apparaissait. On mesure ici la hauteur réelle du
	formulaire dans une fenêtre ouverte, à chaque niveau."
	| window |
	window := app open.
	[ AXPLFormBuilder levels do: [ :lvl |
			| visible formMorph |
			app levelDropList selectItem: lvl.
			visible := (AXPLFramework for: client) visibleFieldsAt: lvl.
			window adapter widget fullBounds.
			formMorph := app formPresenter adapter widget.
			self
				assert: formMorph height >= (visible size * 25)
				description: lvl asString , ' : formulaire haut de ' , formMorph height printString
					, ' pixels pour ' , visible size printString , ' champs' ] ]
		ensure: [ window close ]
]

{ #category : 'tests' }
AXPLFormAppTest >> testLInfobulleEstSurLeWidgetMorphicDuLabel [
	"Ce que Morphic affiche au survol : le balloonText du morph du label,
	dans une vraie fenêtre ouverte (pas seulement le help du presenter).
	Morphic coupe les longues explications en plusieurs lignes : on
	compare les mots, pas les retours à la ligne."
	| window nom |
	nom := app psiEngine readDescription: 'Nom'.
	window := app open.
	[ #( #simple #expert ) do: [ :lvl |
			| label morph |
			app levelDropList selectItem: lvl.
			window adapter widget fullBounds.
			label := app formPresenter labelFor: 'Nom'.
			morph := label adapter widget.
			self
				assert: morph balloonText asString substrings = (nom commentFor: lvl) substrings
				description: lvl asString , ' : morph ' , morph class name , ' balloonText = '
					, morph balloonText printString ] ]
		ensure: [ window close ]
]


{ #category : 'tests' }
AXPLFormAppTest >> testLaListeDesNiveauxEstA15cmDApresAideEtLaFenetreFinitApres [
	"La fenêtre finit juste après la liste des niveaux, avec la même marge
	à droite qu'à gauche de « Fichier ». En Expert, la liste est à 1,5 cm
	(57 pixels) après « Aide » ; sans le menu Ψ (Simple), un peu plus loin.
	La largeur ne change pas d'un niveau à l'autre."
	| window worldExtent |
	worldExtent := self currentWorld extent.
	self currentWorld extent: (worldExtent max: 1600 @ 1000).
	window := app open.
	[ #( #expert #simple ) do: [ :lvl |
			| items fichier aide list win gap |
			app levelDropList selectItem: lvl.
			self currentWorld doOneCycle.
			items := app menuBar adapter widget submorphs select: [ :m | m isKindOf: MenuItemMorph ].
			fichier := items first.
			aide := items last.
			list := app levelDropList adapter widget.
			win := window adapter widget.
			self assert: aide contents asString equals: 'Aide'.
			self assert: win width equals: AXPLFormApp windowWidth.
			self
				assert: ((win right - list right) - (fichier left - win left)) abs <= 3
				description: lvl asString , ' : marge droite ' , (win right - list right) printString
					, ', marge gauche ' , (fichier left - win left) printString.
			gap := list left - aide right.
			lvl = #expert
				ifTrue: [ self assert: (gap between: AXPLFormApp menuGap - 3 and: AXPLFormApp menuGap + 3)
						description: 'Expert : ' , gap printString , ' pixels entre Aide et la liste' ]
				ifFalse: [ self assert: gap > AXPLFormApp menuGap ] ] ]
		ensure: [
			window close.
			self currentWorld extent: worldExtent ]
]

{ #category : 'tests' }
AXPLFormAppTest >> testChoisissezUnNiveauSousLaListe [
	"Écran de départ : « Choisissez un niveau. » juste sous la liste des
	niveaux, aligné sur son bord gauche."
	| window worldExtent message list |
	worldExtent := self currentWorld extent.
	self currentWorld extent: (worldExtent max: 1600 @ 1000).
	window := app open.
	[ window resize: AXPLFormApp windowWidth @ AXPLFormApp neutralHeight.
	self currentWorld doOneCycle.
	message := app bodyContainer layout presenters last.
	list := app levelDropList adapter widget.
	self assert: message label equals: 'Choisissez un niveau.'.
	self assert: (message adapter widget left - list left) abs <= 2.
	self assert: message adapter widget top >= list bottom.
	self assert: message adapter widget top + StandardFonts defaultFont height <= (window adapter widget bottom - 4) ]
		ensure: [
			window close.
			self currentWorld extent: worldExtent ]
]
