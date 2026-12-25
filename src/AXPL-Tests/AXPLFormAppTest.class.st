"
Tests of the AXPLFormApp window without opening it. Covers what had no test
until now and where real crashes were hiding (parsing the options of a choice
field created by Ψ): rendering per level, Ψ access reserved for the most
privileged level, Cancel, validation on saving, explanation of hidden fields.
The dialogs (UIManager) are not tested; the logic they use is extracted from
them and tested here.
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
    "Records and customization stay in memory: those of the image do not count."
    app dossiersDirectory: FileSystem memory / 'dossiers'.
]

{ #category : 'tests' }
AXPLFormAppTest >> testRenduParNiveau [
    "One element per visible field, plus a grouped button if there are hidden fields
    left; Ψ and the trace only at the most privileged level."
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
    "Regression: used tokenize:/trimSeparators, absent from Pharo 13: creating a
    choice field from the Ψ menu crashed."
    self assert: (app parseOptions: ' A, B ,AB,  O ') equals: #('A' 'B' 'AB' 'O').
    self assert: (app parseOptions: 'A, , B') equals: #('A' 'B').
]

{ #category : 'tests' }
AXPLFormAppTest >> testExplicationDesChampsMasquesDonneLeNiveauRequis [
    "② Saying why a field is hidden = saying which level unlocks it."
    | hidden text |
    app levelDropList selectItem: #simple.
    hidden := (AXPLFramework for: client) hiddenFieldsAt: #simple.
    text := app hiddenFieldsExplanationText: hidden.
    self assert: (text includesSubstring: 'Allergies — visible à partir du niveau Expert').
    self assert: (text includesSubstring: 'Médecin Référent — visible à partir du niveau Base').
]

{ #category : 'tests' }
AXPLFormAppTest >> testHauteurSouhaiteeSuitLeNombreDeChamps [
    "Estimate, before measuring on the open window: one row every rowPitch pixels,
    the hidden fields button, the rest of the window."
    self assert: (app desiredHeightFor: 5 hiddenButtonShown: true)
        < (app desiredHeightFor: 11 hiddenButtonShown: true).
    self
        assert: (app desiredHeightFor: 5 hiddenButtonShown: true)
        equals: 5 * AXPLFormApp rowPitch - AXPLFormApp rowSpacing + AXPLFormApp hiddenButtonHeight + AXPLFormApp windowChromeHeight.
    self assert: (app desiredHeightFor: 0 hiddenButtonShown: false) equals: 300.
]

{ #category : 'tests' }
AXPLFormAppTest >> testLesMenusGardentLeurHauteurDansUneGrandeFenetre [
	"Regression: in a window taller than expected (enlarged by hand), the extra
    space went around the menu bar: a large empty strip above and below the
    menus."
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
    "Regression: in Expert, the bottom of the window went below the edge of the
    screen."
    app currentWorld ifNotNil: [ :world |
        self assert: app maxWindowHeight < world height ].
]

{ #category : 'tests' }
AXPLFormAppTest >> testLaFenetreOuverteSAdapteAuNiveau [
    "The height of the rows depends on the computer: the window is adjusted to the
    MEASURED form. At each level, a margin of about 16 pixels remains under the
    last element (last field or hidden fields button), no more, no less, and
    nothing is cut off."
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
    "On opening: no level chosen, no form; at the top, only the Open icon is active."
    self assert: app levelDropList selectedItem isNil.
    self assert: app formContainer layout presenters isEmpty.
    self assert: app bodyContainer layout presenters last label equals: AXPLFormApp neutralMessage.
    self assert: (app commandNamed: 'Ouvrir…') canBeExecuted.
    self deny: (app commandNamed: 'Enregistrer') canBeExecuted.
]

{ #category : 'tests' }
AXPLFormAppTest >> testChoisirUnNiveauAfficheDirectementLeFormulaire [
    "No more Refresh button: the selection is enough."
    app levelDropList selectItem: #base.
    self
        assert: app displayedRowCount
        equals: ((AXPLFramework for: client) visibleFieldsAt: #base) size + 1.
    self assert: (app commandNamed: 'Enregistrer') canBeExecuted.
]

{ #category : 'tests' }
AXPLFormAppTest >> testAnnulerDepuisExpertRevientALEcranNeutre [
    "Regression: from Base/Expert, Cancel reset the list to Simple, which restarted
    the rendering of Simple in a shrunk window."
    app levelDropList selectItem: #expert.
    app resetInterface.
    self assert: app levelDropList selectedItem isNil.
    self assert: app formContainer layout presenters isEmpty.
    self assert: app bodyContainer layout presenters last label equals: AXPLFormApp neutralMessage.
]

{ #category : 'tests' }
AXPLFormAppTest >> testRevenirDExpertASimpleRepartDUnFormulaireNeuf [
    "Regression: the form container was reused from one level to another; its widget
    kept the size of the Expert form, and Simple was displayed with useless
    scroll bars."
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
    "When no scrolling is needed, the form is placed directly: otherwise Morphic's
    scrolling area showed a vertical bar even when everything fitted."
    self assert: ((app formBodyLayoutScrollable: false) presenters includes: app formContainer).
    self deny: ((app formBodyLayoutScrollable: true) presenters includes: app formContainer).
]

{ #category : 'tests' }
AXPLFormAppTest >> testSaisieRefuseeBloqueLEnregistrement [
    "The screen must not be savable as long as it displays a value the object does
    not have."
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
    "Ψ → Modify → the explanation: one precise level, or all at once."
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
    "↶ The form is redrawn: the field created by Ψ disappears."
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
    "The form of the current level is redrawn with the Ψ field."
    self
        assert: app displayedRowCount
        equals: (app framework visibleFieldsAt: #simple) size + 1.
    self assert: (app windowTitle includesSubstring: 'patient1').
    self assert: (app windowTitle includesSubstring: 'Simple').
]

{ #category : 'tests - dossiers' }
AXPLFormAppTest >> testLesChoixSontEnregistresEtRouvertsDansUneVraieFenetre [
	"Regression: in an open window, each new drawing of the form erased the choice
	fields (Spec empties the list when building its widget, and nil was written
	into the object): the choices were not in the STON, or disappeared on
	opening."
	| window sexe |
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	window := app open.
	[ app levelDropList selectItem: #expert.
	(app formPresenter widgetFor: 'Sexe') selectItem: 'Autre'.
	(app formPresenter widgetFor: 'Statut de Sortie') selectItem: 'Transfert'.
	"Changing level redraws the form: the choice remains."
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
	"Without a value, the list chooses nothing by itself (no first choice written
	into the object when the window opens)."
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
    "A record name is never a path."
    app dossiersDirectory: FileSystem memory / 'dossiers'.
    self should: [ app saveDossierAs: '../ailleurs' ] raise: Error.
    self should: [ app saveDossierAs: '   ' ] raise: Error.
    self assert: app dossierNames isEmpty.
]

{ #category : 'tests' }
AXPLFormAppTest >> testLeFormulaireEstDessineParSpecForm [
	"The form of the window is an SFContainerPresenter of Spec-Form
	(pharo-spec/Spec-Form), fed by AXΨL at the chosen level."
	app levelDropList selectItem: #base.
	self assert: (app formPresenter isKindOf: SFContainerPresenter).
	self assert: app formPresenter level equals: #base.
	self assert: (app formContainer layout presenters includes: app formPresenter).
	app resetInterface.
	self assert: app formPresenter isNil.
]

{ #category : 'tests' }
AXPLFormAppTest >> testLeFormulaireAfficheToutesSesLignes [
	"Regression, observed in a real image: the Spec-Form form, added without a
	height, only had the height of one row on screen: only « Nom » appeared. We
	measure here the real height of the form in an open window, at each level."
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
	"What Morphic shows on hover: the balloonText of the label's morph, in a real
	open window (not only the presenter's help). Morphic cuts long explanations
	into several lines: we compare the words, not the line breaks."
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
	"The window ends just after the level list, with the same margin on the right as
	to the left of « Fichier ». In Expert, the list is 1.5 cm (57 pixels) after
	« Aide »; without the Ψ menu (Simple), a little further. The width does not
	change from one level to another."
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
	"Start screen: « Choisissez un niveau. » just under the level list, aligned on
	its left edge."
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
