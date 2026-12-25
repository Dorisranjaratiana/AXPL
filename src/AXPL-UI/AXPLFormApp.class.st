"
""Main presenter of the AXPL framework. It orchestrates all the architectural
relations.
Main slots:
  - framework: the AXPLFramework facade; holds the metaContainer (single source
    of truth) and the only Ψ engine, created once in targetObject:
  - levelDropList: selection of the user level (⑨), to the right of the menus;
    the window title shows the chosen level
  - all actions go through Commander2 commands (AXPLCommand): the menu bar, the
    icon bar next to it and the right-click menu on each field are built by
    Spec with these commands, and their keyboard shortcuts installed by Spec
    (actions:)
  - a single line at the top: the Fichier, Champs, Ψ (most privileged level
    only) and Aide menus, built by Spec from the commands, and the level list on
    the right. No toolbar: no action is in two places. The Ψ commands (isPsi)
    are hidden, not merely greyed out, at the other levels, in the menus and the
    right click;
    💾 STON records stored in dossiersDirectory (by default
    <image>/axpl-dossiers): one file per record (the values), and
    personnalisation/<Class>.ston (the Ψ modifications of the form, shared by
    all records of this class). Opening the window, a new record and opening a
    record load the designer's model, then the customization, then the values
updateInterface: the central method that orchestrates ①②⑦⑧⑨⑩. The form itself
is drawn by Spec-Form (AXPLSpecFormPresenter, package AXPL-SpecForm), under the
level list; AXΨL gives it the visible fields ①, the explanation of each field ②
and the validation of the inputs.
targetObject:: entry point; creates the facade then triggers the rendering.""
"
Class {
	#name : 'AXPLFormApp',
	#superclass : 'SpPresenter',
	#instVars : [
		'levelDropList',
		'formContainer',
		'bodyContainer',
		'statusLabel',
		'targetObject',
		'framework',
		'pendingErrors',
		'dossiersDirectory',
		'currentDossierName',
		'formPresenter',
		'menuContainer',
		'menuBar',
		'savedExtent',
		'menuRow',
		'displayedHidden',
		'formScrolls'
	],
	#category : 'AXPL-UI',
	#package : 'AXPL-UI'
}

{ #category : 'accessing' }
AXPLFormApp class >> neutralHeight [
    "Start screen, before a level is chosen: title bar, menu and level line, and
    « Choisissez un niveau. »; measured on a real window."
    ^ 80 + self menuBarHeight
]

{ #category : 'accessing' }
AXPLFormApp class >> rowPitch [
    "Estimate of one form row, before measuring: an input field is the font height
    + 7 pixels high (24 with Pharo's 17-pixel font; about 30 with a larger
    font), then rowSpacing of space. The window is then adjusted to the
    measurement."
    ^ StandardFonts defaultFont height + 7 + self rowSpacing
]

{ #category : 'accessing' }
AXPLFormApp class >> rowSpacing [
    "The space between two rows of the form (AXPLSpecFormBuilder)."
    ^ 10
]

{ #category : 'accessing' }
AXPLFormApp class >> margin [
    "The inner margin of the window (common standards: 12 to 16)."
    ^ 16
]

{ #category : 'accessing' }
AXPLFormApp class >> hiddenButtonHeight [
    "The « champs masqués » button under the form, and the space above it."
    ^ 36
]

{ #category : 'accessing' }
AXPLFormApp class >> windowChromeHeight [
    "Everything that is not the form: title bar, menu and level line, spacings and
    margins, including 16 pixels under the last field; measured on a real
    window (AXPLFormAppTest)."
    ^ 119
]

{ #category : 'accessing' }
AXPLFormApp class >> windowWidth [
    "Just wide enough for the top line in Expert: margin, Fichier Champs Ψ Aide
    menus, 1.5 cm, level list, margin; the same margin on the right as on the
    left. The same width at every level: the window does not change width when
    the level changes."
    ^ (self windowFrameWidth + self margin) * 2
        + (self menuBarWidthFor: #( 'Fichier' 'Champs' 'Ψ' 'Aide' ))
        + self menuGap
        + self levelListWidth
]

{ #category : 'accessing' }
AXPLFormApp class >> menuBarHeight [
    "The line of menus and level list (28) and the spacing that follows it; measured
    on a real window."
    ^ 36
]

{ #category : 'instance creation' }
AXPLFormApp class >> openOn: anAXPLFramework level: aLevel [
	"Opens the window on this form, at the given level."
	| app |
	app := self new.
	app framework: anAXPLFramework.
	app open.
	app levelDropList selectItem: aLevel.
	^ app
]

{ #category : 'accessing' }
AXPLFormApp class >> neutralMessage [
    ^ 'Choisissez un niveau.'
]

{ #category : 'layout' }
AXPLFormApp >> defaultLayout [
    "A single line at the top: the menus, and the level list on the right. Fixed
    height set on boxes that are never rebuilt: menuContainer is rebuilt at
    each menu change (refreshMenuBar) and Spec then forgot its height; the
    extra space of a large window went around the menus. The level list is
    outside the rebuilt part: rebuilt, a list starting without selection clears
    its choice (verifyInitialStatus)."
    ^ SpBoxLayout newTopToBottom
        spacing: 8;
        borderWidth: self class margin;
        add: self menuRow
            withConstraints: [ :c | c height: 28; expand: false ];
        add: statusLabel expand: false;
        add: bodyContainer expand: true;
        yourself
]

{ #category : 'layout' }
AXPLFormApp >> menuRow [
    "The top line: the menus, just wide enough for their titles, then the level
    list, aligned right. The window is just wide enough (windowWidth) for the
    list to be 1.5 cm (menuGap) after « Aide » in Expert; without the Ψ menu,
    the space is a little larger."
    ^ menuRow ifNil: [
        menuRow := SpBoxLayout newLeftToRight
            add: menuContainer width: self menuBarWidth;
            add: self newLabel expand: true;
            add: levelDropList width: self class levelListWidth;
            yourself ]
]

{ #category : 'layout' }
AXPLFormApp class >> menuGap [
    "1.5 cm between « Aide » and the level list (57 pixels at 96 dpi)."
    ^ 57
]

{ #category : 'layout' }
AXPLFormApp class >> menuBarWidthFor: aCollectionOfTitles [
    "The width of the menu bar up to the right edge of the last title: each title
    and its arrow (+ 20), 3 pixels of separator on each side; measured on
    Pharo's bar (ToolDockingBarMorph)."
    | font |
    font := StandardFonts menuFont.
    ^ (aCollectionOfTitles inject: 0 into: [ :sum :each | sum + (font widthOfString: each) + 20 ])
        + (6 * aCollectionOfTitles size) - 3
]

{ #category : 'layout' }
AXPLFormApp class >> levelListWidth [
    ^ 170
]

{ #category : 'layout' }
AXPLFormApp class >> windowFrameWidth [
    "The border of the Pharo window, on each side, before the margin."
    ^ 5
]

{ #category : 'layout' }
AXPLFormApp >> menuBarWidth [
    "The width of the menu bar up to the right edge of « Aide »: each title and its
    arrow (+ 20), 3 pixels of separator on each side; measured on Pharo's bar
    (ToolDockingBarMorph)."
    ^ self class menuBarWidthFor:
        ((self rootCommandsGroup / 'Menu') entries collect: [ :each | each name ])
]

{ #category : 'layout' }
AXPLFormApp >> fitMenuRow [
    "The Ψ menu appears or disappears with the level: the bar changes width and the
    level list follows it. Only the menu bar is replaced in the line: rebuilt,
    the level list would clear its choice (verifyInitialStatus). To be redone at
    each new bar: when menuContainer changes layout, Spec forgets the width the
    line gave it."
    | constraints |
    menuRow ifNil: [ ^ self ].
    constraints := menuRow constraintsFor: menuContainer.
    constraints width: self menuBarWidth.
    menuRow replace: menuContainer with: menuContainer withConstraints: constraints
]

{ #category : 'layout' }
AXPLFormApp >> formBodyLayoutScrollable: needsScroll [
    "Area under the level list when a level is chosen: the form alone (the buttons
    are at the top, in the icon bar). The form only scrolls if it does not fit
    on the screen: otherwise Morphic's scrolling area showed a vertical bar as
    soon as its content exceeded by a few pixels, even when everything fitted."
    ^ SpBoxLayout newTopToBottom
        spacing: 10;
        add: (needsScroll
            ifTrue: [ SpScrollableLayout with: formContainer ]
            ifFalse: [ formContainer ])
            expand: true;
        yourself
]

{ #category : 'accessing' }
AXPLFormApp >> bodyContainer [
    ^ bodyContainer
]

{ #category : 'accessing' }
AXPLFormApp >> formContainer [

	^ formContainer
]

{ #category : 'accessing' }
AXPLFormApp >> formContainer: anObject [

	formContainer := anObject
]

{ #category : 'initialization' }
AXPLFormApp >> initialize [
    super initialize.
    targetObject := nil.
]

{ #category : 'initialization' }
AXPLFormApp >> initializePresenters [
    statusLabel := self newLabel.
    statusLabel visible: false.
    "No level selected at start (startWithoutSelection must come before items:,
    otherwise Spec2 selects the first one by itself): choosing a level shows its
    form directly, hence no Refresh button, which became redundant."
    levelDropList := self newDropList
        startWithoutSelection;
        items: AXPLFormBuilder levels;
        display: [ :item | 'Niveau : ' , item asString capitalized ];
        help: 'Niveau de l''utilisateur : le formulaire et les commandes s''y adaptent';
        whenSelectedItemChangedDo: [ :item | self updateInterface ].
    formContainer := self newPresenter.
    formContainer layout: SpBoxLayout newVertical.
    bodyContainer := self newPresenter.
    bodyContainer layout: self neutralBodyLayout.
    menuContainer := self newPresenter.
    menuContainer layout: SpBoxLayout newVertical.
    self refreshMenuBar.
]

{ #category : 'initialization' }
AXPLFormApp >> initializeWindow: aWindowPresenter [
    super initializeWindow: aWindowPresenter.
    aWindowPresenter
        title: self windowTitle;
        initialExtent: self class windowWidth @ self class neutralHeight.
    "Keyboard shortcuts of the Fichier, Ψ and Aide commands: Spec installs them in
    the window from the command group given to actions:, and they work whatever
    field has the focus. Set on the presenter itself, they were not installed
    (observed on a real window)."
    aWindowPresenter actions: self windowActionsGroup.
]

{ #category : 'accessing' }
AXPLFormApp >> levelDropList [

	^ levelDropList
]

{ #category : 'accessing' }
AXPLFormApp >> levelDropList: anObject [

	levelDropList := anObject
]

{ #category : 'layout' }
AXPLFormApp >> formHeightFor: aFieldCount [
	"Height of the Spec-Form form: one row every rowPitch pixels (30-pixel input
	field and 10 of space, see AXPLSpecFormBuilder >> visitContainer:). The grid
	shares this height between its rows: it imposes the size of the input
	fields, whatever their natural size."
	^ aFieldCount * self class rowPitch - self class rowSpacing
]

{ #category : 'accessing' }
AXPLFormApp >> displayedRowCount [
	"Rows of the displayed form: one per field (the Spec-Form grid alternates label
	and widget), plus the hidden fields button if there are any."
	formPresenter ifNil: [ ^ 0 ].
	^ (formPresenter layout presenters size // 2)
		+ (formContainer layout presenters size - 1)
]

{ #category : 'updating' }
AXPLFormApp >> currentContext [
	"The displayed context, that of the chosen level (nil on the neutral screen).
	Contexts can be combined (AXPLContext >> &, e.g. « obligatoires
	seulement »): see AXPLContextTest."
	levelDropList selectedItem ifNil: [ ^ nil ].
	^ AXPLContext level: levelDropList selectedItem
]

{ #category : 'accessing' }
AXPLFormApp >> formPresenter [
	"The Spec-Form form of the displayed level (nil on the neutral screen)."
	^ formPresenter
]

{ #category : 'accessing' }
AXPLFormApp >> framework [
	^ framework
]

{ #category : 'accessing' }
AXPLFormApp >> framework: anAXPLFramework [
	"Displays an already prepared form (for example modified by Ψ in a script or a
	scenario) instead of creating a fresh one."
	framework := anAXPLFramework.
	targetObject := anAXPLFramework targetObject
]

{ #category : 'accessing' }
AXPLFormApp >> metaContainer [
	^ framework metaContainer
]

{ #category : 'accessing' }
AXPLFormApp >> psiEngine [
	^ framework psiEngine
]

{ #category : 'initialization' }
AXPLFormApp >> resetInterface [
    "Also cancels the inputs: targetObject is replaced by a fresh instance, not only
    the metaContainer (otherwise the values already typed remained despite
    clicking Cancel)."
    "Back to the neutral start screen: no level selected, no form. Before, Cancel
    reset the list to Simple: from Base or Expert, this selection change
    restarted the rendering of Simple in an already shrunk window (crushed
    fields, scroll bars)."
    self targetObject: targetObject class new.
    self loadSavedCustomization.
    currentDossierName := nil.
    levelDropList resetSelection.
    self showNeutralState.
]

{ #category : 'aide' }
AXPLFormApp >> guideText [
	^ 'AXΨL - Guide d''utilisation

1. Choisir un niveau
   La liste en haut à droite : Simple, Base ou Expert. Le formulaire ne
   montre que les champs utiles à ce niveau ; le bouton « champs
   masqués » dit pourquoi les autres sont cachés. Le titre de la fenêtre
   rappelle le niveau.

2. Remplir le formulaire
   Chaque saisie est vérifiée tout de suite. Survolez le nom d''un champ
   pour son explication ; clic droit : « Pourquoi ce champ ? »
   (Shift+Ctrl+P).

3. Fichier
   Ouvrir… (Shift+Ctrl+O). Enregistrer (Shift+Ctrl+S) : dans le dossier
   ouvert, le nom n''est demandé que la première fois. Enregistrer
   sous… : sous un nouveau nom. Réinitialiser… : efface les saisies,
   après confirmation. Fermer.

4. Champs
   Un sous-menu par champ affiché, avec ses commandes - les mêmes qu''au
   clic droit sur le champ. Elles sont générées depuis la description
   du champ.

5. Ψ - réflexivité (niveau Expert seulement)
   Nouveau champ… (Shift+Ctrl+N), Afficher un champ masqué…,
   Annuler Ψ (Shift+Ctrl+U), Trace Ψ… (Shift+Ctrl+T).
   Au clic droit sur un champ : le renommer, changer son niveau, le rendre obligatoire ou facultatif,
   modifier ses options ou son explication, le monter ou le descendre,
   le masquer, le supprimer. Après un changement de nom, de niveau, de
   choix ou d''obligation, l''explication est signalée « texte non
   revu » : la modifier, ou « Marquer comme revu » si elle reste juste. Un champ masqué garde sa valeur ; un champ
   obligatoire ne peut pas être masqué. Chaque modification est tracée,
   annulable et enregistrée dans la personnalisation du formulaire,
   commune à tous les dossiers.

Aide : ce guide (F1) et « À propos d''AXΨL ».'
]

{ #category : 'aide' }
AXPLFormApp >> aboutText [
	^ 'AXΨL - Framework {A, X, Ψ, L}

A  adaptatif : le formulaire suit le niveau de l''utilisateur
X  explicable : chaque champ dit pourquoi il est là, ou caché
Ψ  réflexif : les descriptions se modifient pendant l''exécution
L  généré : l''interface est produite depuis les descriptions

Pharo 13 · SimpleRene · Spec · Spec-Form · Commander'
]

{ #category : 'aide' }
AXPLFormApp >> openGuide [
    ^ self showText: self guideText title: 'AXΨL - Guide d''utilisation' extent: 520 @ 460
]

{ #category : 'aide' }
AXPLFormApp >> openAbout [
    ^ self showText: self aboutText title: 'À propos d''AXΨL' extent: 440 @ 260
]

{ #category : 'dialogues' }
AXPLFormApp >> showText: aString title: aTitle extent: aPoint [
    "A text to read (guide, about) in the AXΨL window, without blocking."
    | dialog |
    dialog := (self newDialog: aTitle)
        message: aString;
        cancelLabel: nil;
        okLabel: 'Fermer';
        preferredWidth: aPoint x;
        longTextHeight: aPoint y - 110;
        yourself.
    ^ dialog openIn: self blocking: false
]

{ #category : 'dialogues' }
AXPLFormApp >> newDialog: aTitle [
    ^ AXPLDialog new
        title: aTitle;
        yourself
]

{ #category : 'dialogues' }
AXPLFormApp >> runDialog: anAXPLDialog [
    "Opens the input window inside AXΨL's and waits until it is closed. Answers true
    if the user validated it."
    anAXPLDialog openIn: self blocking: true.
    ^ anAXPLDialog isAccepted
]

{ #category : 'dialogues' }
AXPLFormApp >> ask: aQuestion title: aTitle initial: aString okLabel: anOkLabel [
    "An input field; nil if the user cancels. Like UIManager, an answer can be given
    without a window (valueSupplyingAnswer:)."
    | dialog |
    (ProvideAnswerNotification signal: aQuestion) ifNotNil: [ :answer | ^ answer ].
    dialog := (self newDialog: aTitle)
        addText: aQuestion key: #value initial: aString;
        require: #value;
        okLabel: anOkLabel;
        yourself.
    (dialog presenterAt: #value) selectAll.
    ^ (self runDialog: dialog)
        ifTrue: [ dialog valueAt: #value ]
        ifFalse: [ nil ]
]

{ #category : 'dialogues' }
AXPLFormApp >> confirm: aQuestion title: aTitle okLabel: anOkLabel [
    "A question: true if the user clicks on anOkLabel."
    (ProvideAnswerNotification signal: aQuestion) ifNotNil: [ :answer | ^ answer == true ].
    ^ self runDialog: ((self newDialog: aTitle)
        message: aQuestion;
        okLabel: anOkLabel;
        yourself)
]

{ #category : 'dialogues' }
AXPLFormApp >> choose: aLabel title: aTitle from: aCollection initial: anItem okLabel: anOkLabel [
    "A choice in a drop-down list; nil if the user cancels."
    | dialog |
    (ProvideAnswerNotification signal: aTitle) ifNotNil: [ :answer | ^ answer ].
    dialog := (self newDialog: aTitle)
        addChoice: aLabel key: #value from: aCollection initial: anItem;
        okLabel: anOkLabel;
        yourself.
    ^ (self runDialog: dialog)
        ifTrue: [ dialog valueAt: #value ]
        ifFalse: [ nil ]
]

{ #category : 'dialogues' }
AXPLFormApp >> tell: aMessage title: aTitle [
    "A message to read, in the AXΨL window, without blocking."
    (ProvideAnswerNotification signal: aMessage) ifNotNil: [ :answer | ^ nil ].
    ^ (self newDialog: aTitle)
        message: aMessage;
        cancelLabel: nil;
        okLabel: 'OK';
        openIn: self blocking: false
]

{ #category : 'dialogues' }
AXPLFormApp >> inform: aString [
    "Messages stay in the AXΨL window (and not in a corner of the Pharo screen)."
    ^ self tell: aString title: 'AXΨL'
]

{ #category : 'dialogues' }
AXPLFormApp >> dialogArea [
    "The rectangle of the AXΨL window where an input window can open: under the menu
    line, with a margin."
    | main top |
    main := self window adapter widget bounds.
    top := levelDropList adapter
        ifNil: [ main top + 30 + self class menuBarHeight ]
        ifNotNil: [ :adapter | adapter widget bounds bottom ].
    ^ (main left + 12) @ (top + 8) corner: (main right - 12) @ (main bottom - 12)
]

{ #category : 'dialogues' }
AXPLFormApp >> placeDialogWindow: aDialogWindowPresenter [
    "Places the input window INSIDE AXΨL's, centred under the menus. If the AXΨL
    window is too small for it (start screen), it is enlarged during the input,
    then returns to its size."
    | dialog wanted area missing |
    (self window notNil and: [ self window isOpen ]) ifFalse: [ ^ self ].
    dialog := aDialogWindowPresenter adapter widget.
    wanted := aDialogWindowPresenter initialExtent ifNil: [ dialog extent ].
    area := self dialogArea.
    missing := ((wanted - area extent) max: 0 @ 0).
    missing isZero ifFalse: [
        savedExtent ifNil: [ savedExtent := self window adapter widget extent ].
        self window resize: self window adapter widget extent + missing.
        area := self dialogArea ].
    dialog extent: (wanted min: area extent).
    dialog position: area origin + ((area extent - dialog extent) // 2)
]

{ #category : 'dialogues' }
AXPLFormApp >> dialogWindowClosed: aDialogWindowPresenter [
    "The AXΨL window returns to the size it had before the input."
    savedExtent ifNil: [ ^ self ].
    (self window notNil and: [ self window isOpen ])
        ifTrue: [ self window resize: savedExtent ].
    savedExtent := nil
]

{ #category : 'actions' }
AXPLFormApp >> runReset [
    "Reset (Fichier menu) erases the inputs: we ask first."
    (self
        confirm: 'Effacer les saisies et revenir à l''écran de départ ?'
        title: 'Réinitialiser'
        okLabel: 'Réinitialiser')
        ifTrue: [ self resetInterface ]
]

{ #category : 'updating' }
AXPLFormApp >> neutralBodyLayout [
    "« Choisissez un niveau. » just under the level list, aligned with it: the
    message shows where to click."
    ^ SpBoxLayout newLeftToRight
        add: self newLabel expand: true;
        add: (self newLabel label: self class neutralMessage; yourself)
            width: self class levelListWidth;
        yourself
]

{ #category : 'updating' }
AXPLFormApp >> showNeutralState [
    self window ifNotNil: [ :w | w resize: self class windowWidth @ self class neutralHeight ].
    formPresenter := nil.
    formContainer layout: SpBoxLayout newVertical.
    self showStatus: ''.
    bodyContainer layout: self neutralBodyLayout.
    self refreshWindowTitle.
    self refreshMenuBar.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiCreateField [
    "⑥② Ψ creates an entirely new field, in ONE window: name, type, level, options
    (choice field only) and optional explanation."
    | dialog |
    dialog := self newFieldDialog.
    (self runDialog: dialog) ifFalse: [ ^ self ].
    self
        createFieldNamed: (dialog valueAt: #label)
        type: (dialog valueAt: #type)
        level: (dialog valueAt: #level)
        options: (dialog valueAt: #options)
        explanation: (dialog valueAt: #explanation)
]

{ #category : 'psi' }
AXPLFormApp class >> newFieldTypes [
    "The types offered for a field created by Ψ, and their description."
    ^ { 'Texte' -> SRStringDescription. 'Nombre' -> SRNumberDescription.
        'Booléen' -> SRBooleanDescription. 'Date' -> SRDateDescription.
        'Choix' -> SRSingleOptionDescription }
]

{ #category : 'psi' }
AXPLFormApp >> newFieldDialog [
    "The « Nouveau champ » window. Créer stays greyed out as long as the name is
    empty; Options is only active for a choice field."
    | dialog options |
    dialog := (self newDialog: 'Ψ - Nouveau champ')
        addText: 'Nom du champ' key: #label initial: '';
        addChoice: 'Type' key: #type
            from: (self class newFieldTypes collect: [ :each | each key ])
            initial: 'Texte';
        addChoice: 'Niveau' key: #level
            from: AXPLFormBuilder levels
            initial: (levelDropList selectedItem ifNil: [ AXPLFormBuilder levels last ])
            display: [ :each | each asString capitalized ];
        yourself.
    options := dialog addText: 'Options' key: #options initial: ''.
    options placeholder: 'Pour un champ Choix : A, B, C'.
    options enabled: false.
    (dialog addLongText: 'Explication' key: #explanation initial: '')
        placeholder: 'Facultative : aide affichée au survol'.
    (dialog presenterAt: #type) whenSelectedItemChangedDo: [ :type |
        options enabled: type = 'Choix' ].
    dialog require: #label.
    dialog okLabel: 'Créer'.
    ^ dialog
]

{ #category : 'psi' }
AXPLFormApp >> createFieldNamed: aLabel type: aTypeName level: aLevel options: anOptionsString explanation: anExplanation [
    "Creates the field through the Ψ engine (hence traced and undoable)."
    | type |
    type := (self class newFieldTypes detect: [ :each | each key = aTypeName ]) value.
    [ type = SRSingleOptionDescription
        ifTrue: [
            | options |
            options := self parseOptions: anOptionsString.
            options ifEmpty: [ ^ self tell: 'Un champ Choix a besoin d''au moins une option (A, B, C).' title: 'Ψ refusé' ].
            self psiEngine
                createSelectionField: aLabel
                options: options
                level: aLevel
                explanation: anExplanation ]
        ifFalse: [
            self psiEngine
                createField: aLabel
                type: type
                level: aLevel
                explanation: anExplanation ] ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> explanationTargets [
    "Choices offered when modifying an explanation: one precise level, or all levels
    at once."
    ^ (AXPLFormBuilder levels collect: [ :each | each asString ]) asArray
        , #( 'Tous les niveaux' )
]

{ #category : 'psi' }
AXPLFormApp >> currentExplanationOf: aLabel forTarget: anIndex [
    "Text offered in the dialog: the current explanation of the chosen level, or that
    of the field's level for 'Tous les niveaux'."
    | desc levels |
    desc := self psiEngine readDescription: aLabel.
    desc ifNil: [ ^ '' ].
    levels := AXPLFormBuilder levels.
    ^ desc commentFor: (anIndex <= levels size
        ifTrue: [ levels at: anIndex ]
        ifFalse: [ desc level ])
]

{ #category : 'psi' }
AXPLFormApp >> applyExplanation: aText to: aLabel forTarget: anIndex [
    "Applies the explanation through the Ψ engine (hence traced) at the level chosen
    in explanationTargets."
    | levels |
    levels := AXPLFormBuilder levels.
    anIndex <= levels size
        ifTrue: [ self psiEngine updateExplanation: aLabel forLevel: (levels at: anIndex) with: aText ]
        ifFalse: [ self psiEngine updateExplanation: aLabel with: aText ]
]

{ #category : 'psi' }
AXPLFormApp >> runPsiEditExplanation: aLabel [
    "⑤② Ψ modifies the explanation of a field, for one level or for all, in a single
    window: changing the level shows its explanation there."
    | cibles dialog explanation index |
    cibles := self explanationTargets.
    dialog := self newDialog: 'Ψ - Explication de « ' , aLabel , ' »'.
    dialog
        addChoice: 'Pour le niveau' key: #target from: cibles
            initial: (levelDropList selectedItem ifNil: [ cibles first ] ifNotNil: [ :each | each asString ])
            display: [ :each | each capitalized ].
    explanation := dialog addLongText: 'Explication' key: #explanation initial: ''.
    (dialog presenterAt: #target) whenSelectedItemChangedDo: [ :target |
        target ifNotNil: [
            explanation text: (self currentExplanationOf: aLabel forTarget: (cibles indexOf: target)) ] ].
    explanation text: (self currentExplanationOf: aLabel forTarget: (cibles indexOf: (dialog valueAt: #target))).
    (self psiEngine readDescription: aLabel) ifNotNil: [ :desc |
        | levels |
        levels := self psiEngine unreviewedLevelsOf: desc.
        levels ifNotEmpty: [ dialog message: (self unreviewedWarningFor: desc levels: levels) ] ].
    dialog okLabel: 'Enregistrer'.
    (self runDialog: dialog) ifFalse: [ ^ self ].
    index := cibles indexOf: (dialog valueAt: #target).
    [ self applyExplanation: (dialog valueAt: #explanation) to: aLabel forTarget: index ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiChangeLevel: aLabel [
    "⑨ Ψ changes the level that sees this field."
    | desc dialog nouveauNiveau |
    desc := self psiEngine readDescription: aLabel.
    desc ifNil: [ ^ self ].
    dialog := (self newDialog: 'Ψ - Niveau de « ' , aLabel , ' »')
        addChoice: 'Nouveau niveau' key: #level
            from: AXPLFormBuilder levels
            initial: desc level
            display: [ :each | each asString capitalized ];
        okLabel: 'Changer';
        yourself.
    (self runDialog: dialog) ifFalse: [ ^ self ].
    nouveauNiveau := dialog valueAt: #level.
    nouveauNiveau = desc level ifTrue: [ ^ self ].
    [ self psiEngine setLevel: nouveauNiveau ofDescription: aLabel ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiRelabel: aLabel [
    "④ Ψ renames a field."
    | nouveauLabel |
    nouveauLabel := self
        ask: 'Nouveau nom'
        title: 'Ψ - Renommer « ' , aLabel , ' »'
        initial: aLabel
        okLabel: 'Renommer'.
    (nouveauLabel isNil or: [ nouveauLabel isEmpty or: [ nouveauLabel = aLabel ] ]) ifTrue: [ ^ self ].
    [ self psiEngine relabelDescription: aLabel to: nouveauLabel ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiToggleRequired: aLabel [
    "Ψ makes the field required, or optional if it is required (with confirmation)."
    | desc nouvelEtat etat |
    desc := self psiEngine readDescription: aLabel.
    desc ifNil: [ ^ self ].
    nouvelEtat := desc isRequired not.
    etat := nouvelEtat ifTrue: [ 'obligatoire' ] ifFalse: [ 'facultatif' ].
    (self
        confirm: 'Rendre « ' , aLabel , ' » ' , etat , ' ?'
        title: 'Ψ - ' , aLabel
        okLabel: 'Rendre ' , etat) ifFalse: [ ^ self ].
    [ self psiEngine setRequired: nouvelEtat ofDescription: aLabel ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiEditOptions: aLabel [
    "Ψ changes the options of a choice field."
    | desc texte options |
    desc := self psiEngine readDescription: aLabel.
    desc ifNil: [ ^ self ].
    texte := self
        ask: 'Options (A, B, C)'
        title: 'Ψ - Options de « ' , aLabel , ' »'
        initial: (', ' join: (desc options collect: [ :each | each asString ]))
        okLabel: 'Enregistrer'.
    texte ifNil: [ ^ self ].
    options := self parseOptions: texte.
    [ self psiEngine setOptions: options ofDescription: aLabel ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiMove: aLabel by: aStep [
    "⑬ Ψ moves the field up (-1) or down (1) one place, and redraws."
    [ aStep < 0
        ifTrue: [ self psiEngine moveUp: aLabel ]
        ifFalse: [ self psiEngine moveDown: aLabel ] ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiHide: aLabel [
    "⑭ Ψ hides the field, and redraws; a required field is refused."
    [ self psiEngine hide: aLabel ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiShow [
    "⑭ Ψ shows a hidden field again, chosen in the list."
    | labels label |
    labels := self psiEngine hiddenLabels.
    labels ifEmpty: [ ^ self tell: 'Aucun champ masqué.' title: 'Afficher un champ' ].
    label := self choose: 'Champ' title: 'Afficher un champ masqué' from: labels initial: labels first okLabel: 'Afficher'.
    label ifNil: [ ^ self ].
    self psiEngine show: label.
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiReviewExplanation: aLabel [
    "② Shows the texts that are older than a modification, and the modifications;
    if the user confirms they are still right, records the review."
    | desc levels question |
    desc := self psiEngine readDescription: aLabel.
    desc ifNil: [ ^ self ].
    levels := self psiEngine unreviewedLevelsOf: desc.
    levels ifEmpty: [ ^ self ].
    question := String streamContents: [ :stream |
        | texts |
        texts := levels collect: [ :level | desc commentFor: level ].
        (texts withIndexSelect: [ :text :index | (texts indexOf: text) = index ]) do: [ :text |
            stream
                nextPutAll: 'Explication (';
                nextPutAll: (self psiEngine namesOfLevels: (levels select: [ :level | (desc commentFor: level) = text ]));
                nextPutAll: ') : ';
                nextPutAll: text;
                cr ].
        stream
            nextPutAll: (self unreviewedWarningFor: desc levels: levels);
            cr;
            nextPutAll: 'Ce texte est-il encore juste ? Sinon, annulez puis modifiez l''explication.' ].
    (self
        confirm: question
        title: 'Ψ - Revoir l''explication de « ' , aLabel , ' »'
        okLabel: 'Texte juste') ifFalse: [ ^ self ].
    self psiEngine markReviewed: aLabel.
    self updateInterface
]

{ #category : 'private' }
AXPLFormApp >> unreviewedWarningFor: aDescription levels: aCollection [
    "② « Texte non revu », with every modification made after one of these texts."
    | changes |
    changes := OrderedCollection new.
    aCollection do: [ :level |
        (self psiEngine unreviewedChangesOf: aDescription forLevel: level) do: [ :each |
            (changes includes: each) ifFalse: [ changes add: each ] ] ].
    changes sort: [ :a :b | (a at: #seq) <= (b at: #seq) ].
    ^ String streamContents: [ :stream |
        stream nextPutAll: 'Attention : texte non revu'.
        self isPsiAvailable ifTrue: [
            stream
                nextPutAll: ' (';
                nextPutAll: (self psiEngine namesOfLevels: aCollection);
                nextPutAll: ')' ].
        stream nextPutAll: ' depuis :'.
        changes do: [ :each |
            stream cr; nextPutAll: '- '; nextPutAll: (self psiEngine sentenceFor: each) capitalized ] ]
]

{ #category : 'psi' }
AXPLFormApp >> runPsiUndo [
    "↶ Shows the Ψ modification about to be undone, then undoes it."
    self psiEngine canUndo ifFalse: [
        ^ self tell: 'Aucune modification Ψ à annuler.' title: 'Annuler Ψ' ].
    (self
        confirm: 'Défaire : « ' , self psiEngine lastUndoableChange , ' » ?'
        title: 'Annuler Ψ'
        okLabel: 'Défaire') ifFalse: [ ^ self ].
    self undoLastPsiChange
]

{ #category : 'psi' }
AXPLFormApp >> undoLastPsiChange [
    "Undoes the last Ψ intercession and redraws the form at the current level.
    Returns the text of the undone modification."
    | change |
    change := self psiEngine undoLast.
    self updateInterface.
    ^ change
]

{ #category : 'psi' }
AXPLFormApp >> runPsiRemoveField: aLabel [
    "⑥ Ψ removes a whole field from the metaContainer."
    (self
        confirm: 'Supprimer le champ « ' , aLabel , ' » ?'
        title: 'Ψ - Supprimer'
        okLabel: 'Supprimer') ifFalse: [ ^ self ].
    self psiEngine removeField: aLabel.
    self updateInterface.
]

{ #category : 'updating' }
AXPLFormApp >> canSave [
    "Validates each field of the metaContainer (SimpleRene's real rules: beRequired,
    bePositive, custom conditions...) before confirming the save. The values are
    already on targetObject as they are typed (see AXPLSpecVisitor); if all are
    valid, the record (values + Ψ modifications) can be written into a STON
    file. Otherwise, the user is warned and the answer is false."
    | invalides |
    self pendingErrors ifNotEmpty: [ :errors |
        self tell:
            'Impossible d''enregistrer : ces champs affichent une saisie refusée'
            , ' (l''objet garde l''ancienne valeur) :'
            , String cr
            , (errors associations
                inject: ''
                into: [ :acc :each | acc , '- ' , each key , ' : ' , each value asString , String cr ])
            title: 'Enregistrement impossible'.
        ^ false ].
    invalides := self invalidFields.
    invalides isEmpty ifTrue: [ ^ true ].
    self
        tell: (self invalidFieldsText: invalides)
        title: 'Enregistrement impossible'.
    ^ false
]

{ #category : 'updating' }
AXPLFormApp >> invalidFieldsText: aCollectionOfDescriptions [
    "⑧ The list of invalid fields. An invalid field that the user does not see (the
    case of an old record: a required field hidden at this level) is reported as
    hidden, with the reason and what the trace says about it: without that, they
    would not know what to fix."
    | context |
    context := self currentContext.
    ^ aCollectionOfDescriptions
        inject: 'Impossible d''enregistrer, champs invalides :' , String cr
        into: [ :acc :d |
            acc , '- ' , d label
                , ((context accepts: d)
                    ifTrue: [ '' ]
                    ifFalse: [
                        | story |
                        story := self hidingStoryOf: d in: context.
                        ' - masqué dans « ' , context label , ' » ('
                            , (context reasonForHiding: d)
                            , (story ifNil: [ '' ] ifNotNil: [ ', ' , story ])
                            , ') : affichez-le pour le remplir' ])
                , String cr ]
]

{ #category : 'actions' }
AXPLFormApp >> save [
    "Fichier ▸ Enregistrer: writes into the open record without asking anything; the
    name is only asked the first time."
    self canSave ifFalse: [ ^ self ].
    currentDossierName ifNil: [ ^ self runSaveDossierAs ].
    self writeDossierNamed: currentDossierName
]

{ #category : 'actions' }
AXPLFormApp >> saveAs [
    "Fichier ▸ Enregistrer sous…: always asks for a name."
    self canSave ifTrue: [ self runSaveDossierAs ]
]

{ #category : 'updating' }
AXPLFormApp >> showHiddenFieldsExplanation: aCollectionOfDescriptions [
    "② Explains on a single screen why each hidden field is not displayed at the
    current level, instead of one button per field."
    ^ self
        tell: (self hiddenFieldsExplanationText: aCollectionOfDescriptions)
        title: 'Champs masqués'
]

{ #category : 'updating' }
AXPLFormApp >> hiddenFieldsExplanationText: aCollectionOfDescriptions [
    "For each hidden field: the level that unlocks it (the real reason for hiding
    it), then what it means at that level. Before, only the meaning at the
    current level was given; it did not say why the field was hidden nor how to
    see it."
    "The reason comes from the context that hides the field (insufficient level, or
    optional field in « obligatoires seulement »)."
    "⑦ Then what the trace says about it: since when and why it is hidden
    (« masqué depuis le … car son niveau est passé de Simple à Expert »)."
    | context |
    context := self currentContext.
    ^ aCollectionOfDescriptions
        inject: 'Champs masqués - ' , context label , ' :' , String cr
        into: [ :acc :d |
            | required expl story |
            required := AXPLFormBuilder requiredLevelFor: d.
            expl := d commentFor: required.
            story := self hidingStoryOf: d in: context.
            acc , '- ' , d label , ' - ' , (context reasonForHiding: d)
                , (story ifNil: [ '' ] ifNotNil: [ ' (' , story , ')' ])
                , (expl isEmpty ifTrue: [ '' ] ifFalse: [ ' : ' , expl ])
                , String cr ]
]

{ #category : 'updating' }
AXPLFormApp >> hidingStoryOf: aDescription in: aContext [
    "⑦ What the trace says about the hiding of this field in this context, or nil if
    it has been hidden since its declaration. Hidden by the level: the last
    level change (or its creation by Ψ). Hidden because optional: since when it
    has been."
    | level |
    aDescription isHiddenByPsi ifTrue: [ ^ self psiEngine hiddenByPsiSinceText: aDescription ].
    level := aContext explanationLevel.
    (level notNil and: [ ((AXPLContext level: level) accepts: aDescription) not ])
        ifTrue: [ ^ self psiEngine hiddenSinceText: aDescription atLevel: level ].
    ^ self psiEngine optionalSinceText: aDescription
]

{ #category : 'updating' }
AXPLFormApp >> invalidFields [
    "The fields whose current value does not respect SimpleRene's rules (beRequired,
    bePositive, custom conditions)."
    ^ self metaContainer children
        reject: [ :d | d isSatisfiedBy: (d read: targetObject) ]
]

{ #category : 'psi' }
AXPLFormApp >> parseOptions: aString [
    "'A, B ,AB' → #('A' 'B' 'AB'): options of a choice field created by Ψ."
    ^ (((aString substrings: ',') collect: [ :each | each trimBoth ])
        reject: [ :each | each isEmpty ]) asArray
]

{ #category : 'accessing' }
AXPLFormApp >> showTrace [
    "Displays the timestamped Ψ log and also exports it to a text file, to keep a
    trace that can be consulted outside the Pharo image."
    "Each line is recalculated from the events: short text, dated sentence and
    author."
    | text path |
    self psiEngine traceLog isEmpty
        ifTrue: [ ^ self tell: 'Aucune modification Ψ enregistrée.' title: 'Trace Ψ' ].
    text := self psiEngine traceText.
    path := FileLocator workingDirectory / ('axpl-trace-' , (DateAndTime now printString copyReplaceAll: ':' with: '-') , '.txt').
    path writeStreamDo: [ :stream | stream nextPutAll: text ].
    ^ self tell: text , String cr , 'Exportée vers : ' , path fullName title: 'Trace Ψ'
]

{ #category : 'accessing' }
AXPLFormApp >> statusLabel [

	^ statusLabel
]

{ #category : 'accessing' }
AXPLFormApp >> statusLabel: anObject [

	statusLabel := anObject
]

{ #category : 'accessing' }
AXPLFormApp >> targetObject [
	^ targetObject
]

{ #category : 'accessing' }
AXPLFormApp >> targetObject: anObject [
    targetObject := anObject.
    framework := AXPLFramework for: anObject.
]

{ #category : 'layout' }
AXPLFormApp >> resizeWindowFor: visibleFieldCount hiddenButtonShown: hasHiddenButton [
    "Adapts the window height to the number of fields really displayed at this
    level, instead of a fixed height that leaves a large void in Simple/Base and
    barely overflows in Expert."
    "Fixed: we called `self window extent:`, which is only SpPresenter >> extent:
    (^ extent := aPoint): the value was memorised but the already open window
    never moved. SpWindowPresenter >> resize: goes through the Morphic adapter
    and really resizes the window (or waits for it to open)."
    self window ifNotNil: [ :w |
        w resize: self class windowWidth @ ((self desiredHeightFor: visibleFieldCount hiddenButtonShown: hasHiddenButton)
            min: self maxWindowHeight) ].
]

{ #category : 'layout' }
AXPLFormApp >> desiredHeightFor: visibleFieldCount hiddenButtonShown: hasHiddenButton [
    "33 = height of a field row (≈25) + spacing of the visitor (8); 85 = title bar,
    message line, form margin (10), spacings and borders (the buttons and the
    level are in the toolbar, counted in menuBarHeight); measured on a real
    window. The former estimate (41 and 270) left a large void under the fields."
    ^ (self formHeightFor: visibleFieldCount)
        + (hasHiddenButton ifTrue: [ self class hiddenButtonHeight ] ifFalse: [ 0 ])
        + self class windowChromeHeight
        max: 300
]

{ #category : 'layout' }
AXPLFormApp >> maxWindowHeight [
    "Never taller than the Pharo screen: otherwise the bottom of the form goes
    below the edge of the screen. Beyond that, the form area scrolls (see
    defaultLayout)."
    ^ self currentWorld
        ifNil: [ 950 ]
        ifNotNil: [ :world | world height - 40 ]
]

{ #category : 'updating' }
AXPLFormApp >> updateInterface [
    | level context visibleDescs hidden |
    targetObject ifNil: [ ^ self ].
    level := levelDropList selectedItem.
    level ifNil: [ ^ self showNeutralState ].

    "① Adaptive filtering (A), by the current context: the level, possibly combined
    with « obligatoires seulement »."
    context := self currentContext.
    visibleDescs := framework visibleFieldsIn: context.

    "Contextual title; the new widgets display the object's values, so no refused
    input is pending."
    pendingErrors := Dictionary new.
    "Directly: showStatus: would readjust the window to the old form."
    statusLabel label: ''; visible: false.
    self refreshWindowTitle.


    "⑦ Generation of the widgets (L) by Spec-Form: the label / field grid is drawn
    by Spec-Form (pharo-spec/Spec-Form), fed by AXΨL."
    formPresenter := AXPLSpecFormPresenter
        on: framework
        level: level
        fields: visibleDescs
        owner: self
        validationHandler: [ :desc :message | self validationOf: desc changedTo: message ].
    "Right click and shortcuts on each field, with the commands generated from its
    description."
    self installFieldActions: visibleDescs.
    "Explicit height: added with expand: false, the Spec-Form form only received its
    ""natural"" height, that of ONE row of the grid: only the first field (Nom)
    was visible. Observed in a real image."
    hidden := framework hiddenFieldsIn: context.

    "We replace the area under the level list (bodyContainer layout:, an
    ObservableSlot that Spec2 rebuilds on its own) instead of calling self
    update: this rebuild of the whole window, marked obsolete by Spec2, also
    recreated the level list, which, starting without selection, then erased the
    level just chosen (SpMorphicDropListAdapter>>verifyInitialStatus).
    The window takes its final size BEFORE the new form is built: the scrolling
    area (GeneralScrollPaneMorph) stretches its content (spaceFill) to the size
    it has at the moment of construction. Built in the still tall Expert window,
    the Simple form kept that height once the window was reduced, hence scroll
    bars when going back to Simple, never when starting from the neutral screen
    (where the window grows instead of shrinking)."
    self resizeWindowFor: visibleDescs size hiddenButtonShown: hidden notEmpty.
    displayedHidden := hidden.
    formScrolls := (self desiredHeightFor: visibleDescs size hiddenButtonShown: hidden notEmpty)
        > self maxWindowHeight.
    formContainer := self newPresenter.
    formContainer layout: (self formLayoutHeight: (self formHeightFor: visibleDescs size) hidden: hidden).
    bodyContainer layout: (self formBodyLayoutScrollable: formScrolls).
    self fitWindowToForm: hidden.
    self refreshMenuBar.
]

{ #category : 'layout' }
AXPLFormApp >> formLayoutHeight: aFormHeight hidden: hiddenDescriptions [
    "The form, with a fixed height (without which Spec only gives it that of ONE row
    of the grid), then the hidden fields button."
    | layout |
    layout := SpBoxLayout newVertical
        spacing: 8;
        add: formPresenter
            withConstraints: [ :c | c height: aFormHeight; expand: false ];
        yourself.
    "② Hidden fields with explanation (X): a single grouped button rather than one
    per field, so as not to drown the visible fields."
    hiddenDescriptions notEmpty ifTrue: [
        layout add: (self newButton
            icon: (self iconNamed: #help);
            label: hiddenDescriptions size printString , ' champ(s) masqué(s) dans ce contexte - pourquoi ?';
            action: [ self showHiddenFieldsExplanation: hiddenDescriptions ])
            expand: false ].
    ^ layout
]

{ #category : 'layout' }
AXPLFormApp >> fitWindowToForm: hiddenDescriptions [
    "The size of the rows depends on the computer (font, theme): 24 pixels here, 30
    on others. The form is first built with a generous height; we then MEASURE
    where its last row ends, then the form and the window take exactly this
    height, with a margin of margin pixels under the last element."
    | win form top bottom measured buttonPart below height |
    (self window notNil and: [ self window isOpen ]) ifFalse: [ ^ self ].
    (formPresenter notNil and: [ formPresenter adapter notNil ]) ifFalse: [ ^ self ].
    win := self window adapter widget.
    "A status line that has just appeared only moves the form at the next layout
    computation: we request it before measuring."
    statusLabel adapter ifNotNil: [ :adapter | adapter widget layoutChanged ].
    win layoutChanged.
    win fullBounds.
    form := formPresenter adapter widget.
    top := form top.
    bottom := formPresenter layout presenters
        inject: top
        into: [ :max :each |
            each adapter
                ifNil: [ max ]
                ifNotNil: [ :adapter | max max: adapter widget bounds bottom ] ].
    measured := bottom - top + 2.
    buttonPart := hiddenDescriptions isEmpty
        ifTrue: [ 0 ]
        ifFalse: [ formContainer layout presenters last adapter widget height + 8 ].
    "Under the form: the bottom margin (the window border covers it by 2 pixels,
    measured). Not measured on bodyContainer nor on the window content: they
    overflow by the same amount when the form has just been pushed down, and the
    window did not grow."
    below := self class margin - 2.
    height := (top - win top) + measured + buttonPart + below.
    formContainer layout: (self formLayoutHeight: measured hidden: hiddenDescriptions).
    self window resize: self class windowWidth @ (height min: self maxWindowHeight).
    "Taller than the screen once measured: the window stops at the edge of the
    screen and the form scrolls (the window is reduced BEFORE building the
    scrolling area, see updateInterface)."
    (height > self maxWindowHeight and: [ formScrolls ~= true ]) ifTrue: [
        formScrolls := true.
        bodyContainer layout: (self formBodyLayoutScrollable: true) ]
]

{ #category : 'updating' }
AXPLFormApp >> showStatus: aString [
    "The message line, under the menus: hidden when there is nothing to say, so as
    not to leave an empty strip above the form. When it appears or disappears,
    the form moves: the window is readjusted, otherwise the last field was cut."
    | wasVisible |
    wasVisible := statusLabel isVisible.
    statusLabel label: aString.
    statusLabel visible: aString notEmpty.
    (wasVisible ~= aString notEmpty and: [ formPresenter notNil ])
        ifTrue: [ self fitWindowToForm: (displayedHidden ifNil: [ #() ]) ]
]

{ #category : 'updating' }
AXPLFormApp >> windowTitle [
    "« ClientHopital - AXΨL · Expert - patient1 »: the title always says the level
    and the open record."
    | title |
    targetObject ifNil: [ ^ 'Framework {A,X,Ψ,L}' ].
    title := targetObject class name , ' - AXΨL'.
    levelDropList selectedItem ifNotNil: [ :level |
        title := title , ' · ' , level asString capitalized ].
    currentDossierName ifNotNil: [ :name | title := title , ' - ' , name ].
    ^ title
]

{ #category : 'updating' }
AXPLFormApp >> refreshWindowTitle [
    self window ifNotNil: [ :w | w title: self windowTitle ]
]

{ #category : 'accessing' }
AXPLFormApp >> pendingErrors [
    "Fields whose screen shows a refused input: label -> SimpleRene's message. The
    object then keeps its old value; as long as this dictionary is not empty,
    Save refuses."
    ^ pendingErrors ifNil: [ pendingErrors := Dictionary new ]
]

{ #category : 'updating' }
AXPLFormApp >> validationOf: aDescription changedTo: messageOrNil [
    "Called by the visitor at each input. At the top of the window, a SHORT message:
    SimpleRene's full message, sometimes long, widened the whole form beyond the
    window. It remains in the field's tooltip and in the refusal of Save. A
    corrected input removes the error."
    messageOrNil
        ifNil: [ self pendingErrors removeKey: aDescription label ifAbsent: [ ] ]
        ifNotNil: [ self pendingErrors at: aDescription label put: messageOrNil ].
    self showStatus: (messageOrNil
        ifNil: [
            self pendingErrors
                ifEmpty: [ '' ]
                ifNotEmpty: [ :errors | '⚠ ' , errors size printString , ' saisie(s) refusée(s)' ] ]
        ifNotNil: [ '⚠ ' , aDescription label , ' : saisie refusée - survolez le champ' ])
]

{ #category : 'dossiers' }
AXPLFormApp >> dossiersDirectory [
    "💾 Where records are stored; can be changed (tests: in-memory file system)."
    ^ dossiersDirectory ifNil: [ FileLocator imageDirectory asFileReference / 'axpl-dossiers' ]
]

{ #category : 'dossiers' }
AXPLFormApp >> dossiersDirectory: aFileReference [
    dossiersDirectory := aFileReference asFileReference
]

{ #category : 'dossiers' }
AXPLFormApp >> currentDossierName [
    ^ currentDossierName
]

{ #category : 'dossiers' }
AXPLFormApp >> dossierNames [
    "Names of the saved records, sorted."
    self dossiersDirectory exists ifFalse: [ ^ #() ].
    ^ ((self dossiersDirectory files select: [ :f | f extension = 'ston' ])
        collect: [ :f | f basenameWithoutExtension ]) asSortedCollection asArray
]

{ #category : 'dossiers' }
AXPLFormApp >> dossierFileNamed: aName [
    "A simple name, never a path: the record stays in dossiersDirectory."
    | name |
    name := aName trimBoth.
    (name isEmpty or: [ name includesAny: '/\:' ]) ifTrue: [
        Error signal: 'Nom de dossier invalide : « ' , aName , ' » (pas de / \ : ni nom vide).' ].
    ^ self dossiersDirectory / (name , '.ston')
]

{ #category : 'dossiers' }
AXPLFormApp >> customizationFile [
    "💾 The form customization, shared by the records of this class."
    ^ self dossiersDirectory / 'personnalisation' / (targetObject class name , '.ston')
]

{ #category : 'dossiers' }
AXPLFormApp >> savedCustomizationString [
    ^ self customizationFile exists
        ifTrue: [ self customizationFile contents ]
        ifFalse: [ nil ]
]

{ #category : 'dossiers' }
AXPLFormApp >> loadSavedCustomization [
    "Layer 2 on a fresh form: the saved customization, if any. A form already
    modified (scenario, script) is left as it is."
    framework psiEngine events ifNotEmpty: [ ^ self ].
    self savedCustomizationString ifNotNil: [ :customization |
        framework := AXPLFramework for: targetObject customization: customization ]
]

{ #category : 'dossiers' }
AXPLFormApp >> open [
    "The window opens on the customized form."
    self loadSavedCustomization.
    ^ super open
]

{ #category : 'dossiers' }
AXPLFormApp >> customizationChangedElsewhere [
    "True if the saved customization contains modifications that this form does not
    have: another window changed it after it was loaded. Overwriting it would
    lose them."
    | saved mine |
    self savedCustomizationString ifNil: [ ^ false ].
    saved := ((AXPLFramework parse: self savedCustomizationString) at: #events ifAbsent: [ #() ]) asArray.
    mine := framework psiEngine events.
    saved size > mine size ifTrue: [ ^ true ].
    ^ saved ~= (mine first: saved size)
]

{ #category : 'dossiers' }
AXPLFormApp >> saveDossierAs: aName [
    "💾 Writes the form customization, then the record (its values), and remembers
    it as the open record. Returns the record."
    | file |
    file := self dossierFileNamed: aName.
    self customizationChangedElsewhere ifTrue: [
        (self
            confirm: 'La personnalisation du formulaire a été modifiée ailleurs depuis son chargement. '
                , 'La remplacer par celle de ce dossier ? Les modifications faites ailleurs seront perdues.'
            title: 'Personnalisation du formulaire'
            okLabel: 'Remplacer') ifFalse: [ ^ Error signal: 'Enregistrement annulé : la personnalisation enregistrée est gardée.' ] ].
    AXPLFramework write: framework customizationStonString to: self customizationFile.
    AXPLFramework write: framework dossierStonString to: file.
    currentDossierName := file basenameWithoutExtension.
    ^ file
]

{ #category : 'dossiers' }
AXPLFormApp >> openDossier: aName [
    "💾 Replaces the object and the form with those of the record, in layer order:
    designer's model, customization, values. An old record (all in one file) is
    taken over; the chosen level is kept and the form redrawn."
    | loaded |
    loaded := AXPLFramework
        fromDossierString: (self dossierFileNamed: aName) contents
        customization: self savedCustomizationString.
    framework := loaded.
    targetObject := loaded targetObject.
    currentDossierName := aName trimBoth.
    levelDropList selectedItem
        ifNil: [ self showStatus: 'Dossier « ' , currentDossierName , ' » ouvert - choisissez un niveau.' ]
        ifNotNil: [ self updateInterface ].
    (self openingNoteFor: loaded) ifNotNil: [ :note | self showStatus: note ]
]

{ #category : 'dossiers' }
AXPLFormApp >> openingNoteFor: aFramework [
    "What to say on opening: old record taken over, values without a field."
    | parts |
    parts := OrderedCollection new.
    aFramework isMigrated ifTrue: [
        parts add: 'Ancien dossier repris : il sera enregistré en deux fichiers (personnalisation et valeurs)' ].
    aFramework notCarriedLabels ifNotEmpty: [ :labels |
        parts add: 'valeurs non reprises, faute de champ : ' , (', ' join: labels) ].
    parts ifEmpty: [ ^ nil ].
    ^ 'Dossier « ' , currentDossierName , ' » - ' , ('. ' join: parts) , '.'
]

{ #category : 'dossiers' }
AXPLFormApp >> runSaveDossierAs [
    | name |
    name := self
        ask: 'Enregistrer le dossier sous le nom :'
        title: 'Enregistrer sous'
        initial: (currentDossierName ifNil: [ targetObject class name asString ])
        okLabel: 'Enregistrer'.
    (name isNil or: [ name trimBoth isEmpty ]) ifTrue: [ ^ self ].
    ((self dossierNames includes: name trimBoth) and: [ name trimBoth ~= currentDossierName ])
        ifTrue: [
            (self
                confirm: 'Le dossier « ' , name trimBoth , ' » existe déjà. Le remplacer ?'
                title: 'Enregistrer sous'
                okLabel: 'Remplacer') ifFalse: [ ^ self ] ].
    self writeDossierNamed: name trimBoth
]

{ #category : 'dossiers' }
AXPLFormApp >> writeDossierNamed: aName [
    | file |
    file := [ self saveDossierAs: aName ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Enregistrement impossible' ].
    self refreshWindowTitle.
    self showStatus: 'Enregistré : ' , file fullName
]

{ #category : 'dossiers' }
AXPLFormApp >> runOpenDossier [
    | names name |
    names := self dossierNames.
    names ifEmpty: [
        ^ self tell: 'Aucun dossier enregistré dans :' , String cr , self dossiersDirectory fullName title: 'Ouvrir' ].
    name := self choose: 'Dossier' title: 'Ouvrir un dossier' from: names initial: names first okLabel: 'Ouvrir'.
    name ifNil: [ ^ self ].
    [ self openDossier: name ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ouverture impossible' ].
    levelDropList selectedItem ifNotNil: [
        self showStatus: 'Dossier « ' , name , ' » ouvert.' ]
]

{ #category : 'commands' }
AXPLFormApp class >> buildCommandsGroupWith: anAXPLFormApp forRoot: rootCommandGroup [
	"The commands are CmCommands (Commander2); Spec turns them into the menu bar.
	The Champs group is generated from the displayed descriptions."
	rootCommandGroup register: (self buildMenuBarGroupWith: anAXPLFormApp)
]

{ #category : 'commands' }
AXPLFormApp class >> buildFieldsGroupWith: anAXPLFormApp [
	"One submenu per displayed field, filled with the commands that AXPLFieldCommand
	generates for its description."
	| group |
	group := (CmCommandGroup named: 'Champs') asSpecGroup.
	group description: 'Commandes générées depuis les descriptions des champs affichés.'.
	anAXPLFormApp displayedFields do: [ :description |
		group register: (self buildFieldGroupFor: description with: anAXPLFormApp) ].
	"Without a level, no field: a greyed entry explains it. An empty menu would crash
	Pharo when opening (SubscriptOutOfBounds)."
	group entries ifEmpty: [ group register: AXPLNoFieldCommand forSpec ].
	^ group
]

{ #category : 'commands' }
AXPLFormApp class >> buildFieldGroupFor: aDescription with: anAXPLFormApp [
	"The commands of ONE field, generated from its description: the same group serves
	the Champs menu and the right click on the field. The Ψ commands are only
	there at the most privileged level."
	| group |
	group := (CmCommandGroup named: aDescription label) asSpecGroup.
	((AXPLFieldCommand commandsFor: aDescription)
		select: [ :command | anAXPLFormApp shows: command class ])
		do: [ :command | group register: command asSpecCommand ].
	^ group
]

{ #category : 'commands' }
AXPLFormApp class >> section: aName with: aCollectionOfCommandClasses [
	"A part of a menu: Spec separates it from the others with a line."
	| group |
	group := (CmCommandGroup named: aName) asSpecGroup.
	group beDisplayedAsGroup.
	aCollectionOfCommandClasses do: [ :each | group register: each forSpec ].
	^ group
]

{ #category : 'commands' }
AXPLFormApp class >> buildFileGroupWith: anAXPLFormApp [
	^ (CmCommandGroup named: 'Fichier') asSpecGroup
		register: (self section: 'Dossier' with: { AXPLOpenDossierCommand. AXPLSaveCommand. AXPLSaveAsCommand });
		register: (self section: 'Effacer' with: { AXPLResetCommand });
		register: (self section: 'Fenêtre' with: { AXPLCloseCommand });
		yourself
]

{ #category : 'commands' }
AXPLFormApp class >> buildHelpGroupWith: anAXPLFormApp [
	^ (CmCommandGroup named: 'Aide') asSpecGroup
		register: AXPLGuideCommand forSpec;
		register: AXPLAboutCommand forSpec;
		yourself
]

{ #category : 'commands' }
AXPLFormApp class >> buildPsiGroupWith: anAXPLFormApp [
	^ (CmCommandGroup named: 'Ψ') asSpecGroup
		register: (self section: 'Créer' with: { AXPLPsiCreateFieldCommand });
		register: (self section: 'Visibilité' with: { AXPLPsiShowFieldCommand });
		register: (self section: 'Historique' with: { AXPLPsiUndoCommand. AXPLTraceCommand });
		yourself
]

{ #category : 'commands' }
AXPLFormApp class >> buildMenuBarGroupWith: anAXPLFormApp [
	"Fichier, Champs, Ψ (most privileged level only), Aide. beDisplayedAsGroup:
	otherwise Spec displays this group as ONE « Menu » menu containing the others
	(observed by the CI)."
	| group |
	group := (CmCommandGroup named: 'Menu') asSpecGroup.
	group beDisplayedAsGroup.
	group register: (self buildFileGroupWith: anAXPLFormApp).
	group register: (self buildFieldsGroupWith: anAXPLFormApp).
	anAXPLFormApp isPsiAvailable ifTrue: [
		group register: (self buildPsiGroupWith: anAXPLFormApp) ].
	group register: (self buildHelpGroupWith: anAXPLFormApp).
	^ group
]

{ #category : 'commands' }
AXPLFormApp >> withThisContext: aCommandOrGroup [
	"Gives the window as context to all the commands of the group (what Spec does for
	rootCommandsGroup)."
	^ SpRecursiveContextSetter visit: aCommandOrGroup toSetContext: self
]

{ #category : 'commands' }
AXPLFormApp >> commandNamed: aName [
	"The command with this name in the menus, wherever it is (a menu can be made of
	parts separated by a line), or nil."
	| search |
	search := nil.
	search := [ :group |
		group entries do: [ :each |
			each name = aName ifTrue: [ ^ each ].
			(each respondsTo: #entries) ifTrue: [ search value: each ] ] ].
	search value: self menuCommands.
	^ nil
]

{ #category : 'commands' }
AXPLFormApp >> menuCommands [
	"The « Menu » group: the commands of the menu bar."
	^ self rootCommandsGroup / 'Menu'
]

{ #category : 'commands' }
AXPLFormApp >> fieldActionsFor: aDescription [
	"The commands of the field, for its right click and its shortcuts."
	^ self withThisContext: (self class buildFieldGroupFor: aDescription with: self)
]

{ #category : 'commands' }
AXPLFormApp >> installFieldActions: aCollectionOfDescriptions [
	"Spec builds the right-click menu and the shortcuts of each field with its
	commands (actions:): on the label and on the input field. A LabelMorph does
	not react to the right click on its own, hence the button listener; the menu
	is opened by openWithSpecAtPointer, because Spec's generic path
	(showContextMenu) crashes for a label in Pharo 13 (MenuMorph does not
	understand #open); observed on a real window."
	aCollectionOfDescriptions do: [ :description |
		(formPresenter labelFor: description label) ifNotNil: [ :label |
			label actions: (self fieldActionsFor: description).
			label eventHandler whenMouseDownDo: [ :event |
				event yellowButtonPressed ifTrue: [
					label actions asMenuPresenter openWithSpecAtPointer ] ] ].
		(formPresenter widgetFor: description label) ifNotNil: [ :widget |
			widget actions: (self fieldActionsFor: description) ] ]
]

{ #category : 'commands' }
AXPLFormApp >> fieldActionsAt: aLabel [
	"The command group of the right click on the field with this label (nil if it is
	not displayed)."
	formPresenter ifNil: [ ^ nil ].
	^ (formPresenter labelFor: aLabel) ifNotNil: [ :label | label actions ]
]

{ #category : 'commands' }
AXPLFormApp >> windowActionsGroup [
	"The Fichier, Ψ and Aide commands: Spec installs their keyboard shortcuts in the
	window."
	^ self withThisContext: ((CmCommandGroup named: 'Fenêtre') asSpecGroup
		register: (self class buildFileGroupWith: self);
		register: (self class buildPsiGroupWith: self);
		register: (self class buildHelpGroupWith: self);
		yourself)
]

{ #category : 'testing' }
AXPLFormApp >> shows: aCommandClass [
	"The Ψ commands are only shown at the most privileged level: elsewhere they are
	hidden, not greyed out."
	^ aCommandClass isPsi not or: [ self isPsiAvailable ]
]

{ #category : 'commands' }
AXPLFormApp >> displayedFields [
	"The descriptions of the fields displayed in the current context."
	framework ifNil: [ ^ #() ].
	^ self currentContext
		ifNil: [ #() ]
		ifNotNil: [ :context | framework visibleFieldsIn: context ]
]

{ #category : 'testing' }
AXPLFormApp >> isPsiAvailable [
	"Ψ is reserved for the most privileged level."
	^ levelDropList selectedItem = AXPLFormBuilder mostPrivilegedLevel
]

{ #category : 'accessing' }
AXPLFormApp >> menuBar [
	"The menu bar (SpMenuBarPresenter), built from the commands."
	^ menuBar
]

{ #category : 'commands' }
AXPLFormApp >> refreshMenuBar [
	"The menus follow the form: they are rebuilt from the commands at each change
	(level, context, Ψ)."
	menuBar := (self rootCommandsGroup / 'Menu') asMenuBarPresenter.
	menuContainer layout: (SpBoxLayout newVertical
		add: menuBar;
		yourself).
	self fitMenuRow
]
