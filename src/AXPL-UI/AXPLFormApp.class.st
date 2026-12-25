"
""Presenter principal du framework AXPL. Orchestre toutes les relations architecturales.
Slots principaux :
  - framework : la façade AXPLFramework — porte le metaContainer (source
    unique de vérité) et l'unique moteur Ψ, créés une seule fois dans targetObject:
  - levelDropList : sélection du niveau utilisateur (⑨), à droite des
    menus ; le titre de la fenêtre indique le niveau choisi
  - les actions passent toutes par des commandes Commander2 (AXPLCommand) : la barre de menus, la barre d'icônes à côté d'elle et le
    menu du clic droit sur chaque champ sont construits par Spec avec ces
    commandes, et leurs raccourcis clavier installés par Spec (actions:)
  - une seule ligne en haut : les menus Fichier, Champs, Ψ (niveau le
    plus privilégié seulement) et Aide, construits par Spec depuis les
    commandes, et la liste des niveaux à droite. Pas de barre d'outils :
    aucune action n'est à deux endroits. Les commandes Ψ (isPsi) sont
    cachées — pas seulement grisées — aux autres niveaux, dans les menus
    et le clic droit ;
    💾 dossiers STON rangés dans dossiersDirectory (par défaut
    <image>/axpl-dossiers) : un fichier par dossier (les valeurs), et
    personnalisation/<Classe>.ston (les modifications Ψ du formulaire,
    communes à tous les dossiers de cette classe). L'ouverture de la
    fenêtre, un nouveau dossier et l'ouverture d'un dossier chargent le
    modèle du concepteur, puis la personnalisation, puis les valeurs
updateInterface : méthode centrale qui orchestre ①②⑦⑧⑨⑩. Le formulaire
lui-même est dessiné par Spec-Form (AXPLSpecFormPresenter, package
AXPL-SpecForm), sous la liste des niveaux ; AXΨL lui donne les champs
visibles ①, l'explication de chaque champ ② et la validation des saisies.
targetObject: : point d'entrée — crée la façade puis déclenche le rendu.""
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
    "Écran de départ, avant le choix d'un niveau : barre de titre, ligne
    des menus et du niveau, et « Choisissez un niveau. » — mesuré sur une
    vraie fenêtre."
    ^ 80 + self menuBarHeight
]

{ #category : 'accessing' }
AXPLFormApp class >> rowPitch [
    "Estimation d'une ligne du formulaire, avant la mesure : une zone de
    saisie fait la hauteur de la police + 7 pixels (24 avec la police de
    17 pixels de Pharo ; environ 30 avec une police plus grande), puis
    rowSpacing d'espace. La fenêtre est ensuite ajustée sur la mesure."
    ^ StandardFonts defaultFont height + 7 + self rowSpacing
]

{ #category : 'accessing' }
AXPLFormApp class >> rowSpacing [
    "L'espace entre deux lignes du formulaire (AXPLSpecFormBuilder)."
    ^ 10
]

{ #category : 'accessing' }
AXPLFormApp class >> margin [
    "La marge intérieure de la fenêtre (normes courantes : 12 à 16)."
    ^ 16
]

{ #category : 'accessing' }
AXPLFormApp class >> hiddenButtonHeight [
    "Le bouton « champs masqués » sous le formulaire, et l'espace au-dessus."
    ^ 36
]

{ #category : 'accessing' }
AXPLFormApp class >> windowChromeHeight [
    "Tout ce qui n'est pas le formulaire : barre de titre, ligne des menus
    et du niveau, espacements et marges, dont 16 pixels sous le dernier
    champ — mesuré sur une vraie fenêtre (AXPLFormAppTest)."
    ^ 119
]

{ #category : 'accessing' }
AXPLFormApp class >> windowWidth [
    "Juste assez large pour la ligne du haut en Expert : marge, menus
    Fichier Champs Ψ Aide, 1,5 cm, liste des niveaux, marge — la même
    marge à droite qu'à gauche. La même largeur à tous les niveaux : la
    fenêtre ne change pas de largeur quand on change de niveau."
    ^ (self windowFrameWidth + self margin) * 2
        + (self menuBarWidthFor: #( 'Fichier' 'Champs' 'Ψ' 'Aide' ))
        + self menuGap
        + self levelListWidth
]

{ #category : 'accessing' }
AXPLFormApp class >> menuBarHeight [
    "La ligne des menus et de la liste des niveaux (28) et l'espacement
    qui la suit — mesurés sur une vraie fenêtre."
    ^ 36
]

{ #category : 'instance creation' }
AXPLFormApp class >> openOn: anAXPLFramework level: aLevel [
	"Ouvre la fenêtre sur ce formulaire, au niveau donné."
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
    "Une seule ligne en haut : les menus, et la liste des niveaux à droite.
    Hauteur fixe posée sur des boîtes jamais reconstruites : menuContainer
    est reconstruit à chaque changement de menus (refreshMenuBar) et Spec
    oubliait alors sa hauteur — la place en trop d'une grande fenêtre
    allait autour des menus. La liste des niveaux est hors de la partie
    reconstruite : reconstruite, une liste démarrant sans sélection
    efface son choix (verifyInitialStatus)."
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
    "La ligne du haut : les menus, juste assez larges pour leurs titres,
    puis la liste des niveaux, calée à droite. La fenêtre est juste assez
    large (windowWidth) pour qu'en Expert la liste soit à 1,5 cm (menuGap)
    après « Aide » ; sans le menu Ψ, l'espace est un peu plus grand."
    ^ menuRow ifNil: [
        menuRow := SpBoxLayout newLeftToRight
            add: menuContainer width: self menuBarWidth;
            add: self newLabel expand: true;
            add: levelDropList width: self class levelListWidth;
            yourself ]
]

{ #category : 'layout' }
AXPLFormApp class >> menuGap [
    "1,5 cm entre « Aide » et la liste des niveaux (57 pixels à 96 ppp)."
    ^ 57
]

{ #category : 'layout' }
AXPLFormApp class >> menuBarWidthFor: aCollectionOfTitles [
    "La largeur de la barre de menus jusqu'au bord droit du dernier
    titre : chaque titre et sa flèche (+ 20), 3 pixels de séparateur de
    chaque côté — mesuré sur la barre de Pharo (ToolDockingBarMorph)."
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
    "Le bord de la fenêtre Pharo, de chaque côté, avant la marge."
    ^ 5
]

{ #category : 'layout' }
AXPLFormApp >> menuBarWidth [
    "La largeur de la barre de menus jusqu'au bord droit d'« Aide » :
    chaque titre et sa flèche (+ 20), 3 pixels de séparateur de chaque
    côté — mesuré sur la barre de Pharo (ToolDockingBarMorph)."
    ^ self class menuBarWidthFor:
        ((self rootCommandsGroup / 'Menu') entries collect: [ :each | each name ])
]

{ #category : 'layout' }
AXPLFormApp >> fitMenuRow [
    "Le menu Ψ apparaît ou disparaît avec le niveau : la barre change de
    largeur et la liste des niveaux la suit. Seule la barre de menus est
    remplacée dans la ligne : reconstruite, la liste des niveaux
    effacerait son choix (verifyInitialStatus). À refaire à chaque
    nouvelle barre : quand menuContainer change de layout, Spec oublie la
    largeur que la ligne lui donnait."
    | constraints |
    menuRow ifNil: [ ^ self ].
    constraints := menuRow constraintsFor: menuContainer.
    constraints width: self menuBarWidth.
    menuRow replace: menuContainer with: menuContainer withConstraints: constraints
]

{ #category : 'layout' }
AXPLFormApp >> formBodyLayoutScrollable: needsScroll [
    "Zone sous la liste des niveaux quand un niveau est choisi : le
    formulaire seul (les boutons sont en haut, dans la barre d'icônes).
    Le formulaire n'est défilant que s'il ne tient pas à l'écran : la
    zone défilante de Morphic affichait sinon une barre verticale dès que
    son contenu dépassait de quelques pixels, même quand tout tenait."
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
    "Aucun niveau sélectionné au départ (startWithoutSelection doit précéder
    items:, sinon Spec2 sélectionne d'office le premier) : choisir un
    niveau affiche directement son formulaire — d'où l'absence de bouton
    Rafraîchir, devenu redondant."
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
    "Raccourcis clavier des commandes Fichier, Ψ et Aide : Spec les installe
    dans la fenêtre depuis le groupe de commandes donné à actions:, et ils
    marchent quel que soit le champ qui a le focus. Posés sur le
    presenter lui-même, ils n'étaient pas installés (constaté sur une
    vraie fenêtre)."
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
	"Hauteur du formulaire Spec-Form : une ligne tous les rowPitch pixels
	(zone de saisie de 30 pixels et 10 d'espace, cf. AXPLSpecFormBuilder
	>> visitContainer:). La grille répartit cette hauteur entre ses
	lignes : elle impose la taille des zones de saisie, quelle que soit
	leur taille naturelle."
	^ aFieldCount * self class rowPitch - self class rowSpacing
]

{ #category : 'accessing' }
AXPLFormApp >> displayedRowCount [
	"Lignes du formulaire affiché : une par champ (la grille Spec-Form
	alterne label et widget), plus le bouton des champs masqués s'il y en a."
	formPresenter ifNil: [ ^ 0 ].
	^ (formPresenter layout presenters size // 2)
		+ (formContainer layout presenters size - 1)
]

{ #category : 'updating' }
AXPLFormApp >> currentContext [
	"Le contexte affiché — celui du niveau choisi (nil sur
	l'écran neutre). Les contextes se combinent (AXPLContext >> &, ex.
	« obligatoires seulement ») : voir AXPLContextTest."
	levelDropList selectedItem ifNil: [ ^ nil ].
	^ AXPLContext level: levelDropList selectedItem
]

{ #category : 'accessing' }
AXPLFormApp >> formPresenter [
	"Le formulaire Spec-Form du niveau affiché (nil sur l'écran neutre)."
	^ formPresenter
]

{ #category : 'accessing' }
AXPLFormApp >> framework [
	^ framework
]

{ #category : 'accessing' }
AXPLFormApp >> framework: anAXPLFramework [
	"Affiche un formulaire déjà préparé (par exemple modifié par Ψ dans
	un script ou un scénario) au lieu d'en créer un neuf."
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
    "Annule aussi les saisies : targetObject est remplacé par une instance
    fraîche, pas seulement le metaContainer (sinon les valeurs déjà tapées
    restaient malgré le clic sur Annuler)."
    "Revient à l'écran neutre de départ : aucun niveau sélectionné, aucun
    formulaire. Avant, Annuler remettait la liste sur Simple : depuis Base
    ou Expert, ce changement de sélection relançait le rendu de Simple dans
    une fenêtre déjà réduite (champs écrasés, barres de défilement)."
    self targetObject: targetObject class new.
    self loadSavedCustomization.
    currentDossierName := nil.
    levelDropList resetSelection.
    self showNeutralState.
]

{ #category : 'aide' }
AXPLFormApp >> guideText [
	^ 'AXΨL — Guide d''utilisation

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
   Un sous-menu par champ affiché, avec ses commandes — les mêmes qu''au
   clic droit sur le champ. Elles sont générées depuis la description
   du champ.

5. Ψ — réflexivité (niveau Expert seulement)
   Nouveau champ… (Shift+Ctrl+N), Afficher un champ masqué…,
   Annuler Ψ (Shift+Ctrl+U), Trace Ψ… (Shift+Ctrl+T).
   Au clic droit sur un champ : le renommer, changer son niveau, le rendre obligatoire ou facultatif,
   modifier ses options ou son explication, le monter ou le descendre,
   le masquer, le supprimer. Un champ masqué garde sa valeur ; un champ
   obligatoire ne peut pas être masqué. Chaque modification est tracée,
   annulable et enregistrée dans la personnalisation du formulaire,
   commune à tous les dossiers.

Aide : ce guide (F1) et « À propos d''AXΨL ».'
]

{ #category : 'aide' }
AXPLFormApp >> aboutText [
	^ 'AXΨL — Framework {A, X, Ψ, L}

A  adaptatif : le formulaire suit le niveau de l''utilisateur
X  explicable : chaque champ dit pourquoi il est là, ou caché
Ψ  réflexif : les descriptions se modifient pendant l''exécution
L  généré : l''interface est produite depuis les descriptions

Pharo 13 · SimpleRene · Spec · Spec-Form · Commander'
]

{ #category : 'aide' }
AXPLFormApp >> openGuide [
    ^ self showText: self guideText title: 'AXΨL — Guide d''utilisation' extent: 520 @ 460
]

{ #category : 'aide' }
AXPLFormApp >> openAbout [
    ^ self showText: self aboutText title: 'À propos d''AXΨL' extent: 440 @ 260
]

{ #category : 'dialogues' }
AXPLFormApp >> showText: aString title: aTitle extent: aPoint [
    "Un texte à lire (guide, à propos) dans la fenêtre AXΨL, sans bloquer."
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
    "Ouvre la fenêtre de saisie dans celle d'AXΨL et attend qu'elle soit
    fermée. Répond true si l'utilisateur l'a validée."
    anAXPLDialog openIn: self blocking: true.
    ^ anAXPLDialog isAccepted
]

{ #category : 'dialogues' }
AXPLFormApp >> ask: aQuestion title: aTitle initial: aString okLabel: anOkLabel [
    "Une zone de saisie ; nil si l'utilisateur annule. Comme UIManager,
    une réponse peut être donnée sans fenêtre (valueSupplyingAnswer:)."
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
    "Une question : true si l'utilisateur clique sur anOkLabel."
    (ProvideAnswerNotification signal: aQuestion) ifNotNil: [ :answer | ^ answer == true ].
    ^ self runDialog: ((self newDialog: aTitle)
        message: aQuestion;
        okLabel: anOkLabel;
        yourself)
]

{ #category : 'dialogues' }
AXPLFormApp >> choose: aLabel title: aTitle from: aCollection initial: anItem okLabel: anOkLabel [
    "Un choix dans une liste déroulante ; nil si l'utilisateur annule."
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
    "Un message à lire, dans la fenêtre AXΨL, sans bloquer."
    (ProvideAnswerNotification signal: aMessage) ifNotNil: [ :answer | ^ nil ].
    ^ (self newDialog: aTitle)
        message: aMessage;
        cancelLabel: nil;
        okLabel: 'OK';
        openIn: self blocking: false
]

{ #category : 'dialogues' }
AXPLFormApp >> inform: aString [
    "Les messages restent dans la fenêtre AXΨL (et non dans un coin de
    l'écran de Pharo)."
    ^ self tell: aString title: 'AXΨL'
]

{ #category : 'dialogues' }
AXPLFormApp >> dialogArea [
    "Le rectangle de la fenêtre AXΨL où une fenêtre de saisie peut
    s'ouvrir : sous la ligne des menus, avec une marge."
    | main top |
    main := self window adapter widget bounds.
    top := levelDropList adapter
        ifNil: [ main top + 30 + self class menuBarHeight ]
        ifNotNil: [ :adapter | adapter widget bounds bottom ].
    ^ (main left + 12) @ (top + 8) corner: (main right - 12) @ (main bottom - 12)
]

{ #category : 'dialogues' }
AXPLFormApp >> placeDialogWindow: aDialogWindowPresenter [
    "Place la fenêtre de saisie DANS celle d'AXΨL, centrée sous les menus.
    Si la fenêtre AXΨL est trop petite pour elle (écran de départ), elle
    est agrandie le temps de la saisie, puis reprend sa taille."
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
    "La fenêtre AXΨL reprend la taille qu'elle avait avant la saisie."
    savedExtent ifNil: [ ^ self ].
    (self window notNil and: [ self window isOpen ])
        ifTrue: [ self window resize: savedExtent ].
    savedExtent := nil
]

{ #category : 'actions' }
AXPLFormApp >> runReset [
    "Réinitialiser (menu Fichier) efface les saisies : on demande d'abord."
    (self
        confirm: 'Effacer les saisies et revenir à l''écran de départ ?'
        title: 'Réinitialiser'
        okLabel: 'Réinitialiser')
        ifTrue: [ self resetInterface ]
]

{ #category : 'updating' }
AXPLFormApp >> neutralBodyLayout [
    "« Choisissez un niveau. » juste sous la liste des niveaux, aligné
    sur elle : le message montre où cliquer."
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
    "⑥② Ψ crée un champ entièrement nouveau, en UNE fenêtre : nom, type,
    niveau, options (champ à choix seulement) et explication facultative."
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
    "Les types proposés pour un champ créé par Ψ, et leur description."
    ^ { 'Texte' -> SRStringDescription. 'Nombre' -> SRNumberDescription.
        'Booléen' -> SRBooleanDescription. 'Date' -> SRDateDescription.
        'Choix' -> SRSingleOptionDescription }
]

{ #category : 'psi' }
AXPLFormApp >> newFieldDialog [
    "La fenêtre « Nouveau champ ». Créer reste grisé tant que le nom est
    vide ; Options n'est actif que pour un champ à choix."
    | dialog options |
    dialog := (self newDialog: 'Ψ — Nouveau champ')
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
    "Crée le champ par le moteur Ψ (donc tracé et annulable)."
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
    "Choix proposés pour modifier une explication : un niveau précis, ou
    tous les niveaux à la fois."
    ^ (AXPLFormBuilder levels collect: [ :each | each asString ]) asArray
        , #( 'Tous les niveaux' )
]

{ #category : 'psi' }
AXPLFormApp >> currentExplanationOf: aLabel forTarget: anIndex [
    "Texte proposé dans le dialogue : l'explication actuelle du niveau
    choisi, ou celle du niveau du champ pour 'Tous les niveaux'."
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
    "Applique l'explication via le moteur Ψ (donc tracée) au niveau
    choisi dans explanationTargets."
    | levels |
    levels := AXPLFormBuilder levels.
    anIndex <= levels size
        ifTrue: [ self psiEngine updateExplanation: aLabel forLevel: (levels at: anIndex) with: aText ]
        ifFalse: [ self psiEngine updateExplanation: aLabel with: aText ]
]

{ #category : 'psi' }
AXPLFormApp >> runPsiEditExplanation: aLabel [
    "⑤② Ψ modifie l'explication d'un champ, pour un niveau ou pour tous,
    dans une seule fenêtre : changer le niveau y montre son explication."
    | cibles dialog explanation index |
    cibles := self explanationTargets.
    dialog := self newDialog: 'Ψ — Explication de « ' , aLabel , ' »'.
    dialog
        addChoice: 'Pour le niveau' key: #target from: cibles
            initial: (levelDropList selectedItem ifNil: [ cibles first ] ifNotNil: [ :each | each asString ])
            display: [ :each | each capitalized ].
    explanation := dialog addLongText: 'Explication' key: #explanation initial: ''.
    (dialog presenterAt: #target) whenSelectedItemChangedDo: [ :target |
        target ifNotNil: [
            explanation text: (self currentExplanationOf: aLabel forTarget: (cibles indexOf: target)) ] ].
    explanation text: (self currentExplanationOf: aLabel forTarget: (cibles indexOf: (dialog valueAt: #target))).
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
    "⑨ Ψ change le niveau qui voit ce champ."
    | desc dialog nouveauNiveau |
    desc := self psiEngine readDescription: aLabel.
    desc ifNil: [ ^ self ].
    dialog := (self newDialog: 'Ψ — Niveau de « ' , aLabel , ' »')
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
    "④ Ψ renomme un champ."
    | nouveauLabel |
    nouveauLabel := self
        ask: 'Nouveau nom'
        title: 'Ψ — Renommer « ' , aLabel , ' »'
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
    "Ψ rend le champ obligatoire, ou facultatif s'il l'est (avec confirmation)."
    | desc nouvelEtat etat |
    desc := self psiEngine readDescription: aLabel.
    desc ifNil: [ ^ self ].
    nouvelEtat := desc isRequired not.
    etat := nouvelEtat ifTrue: [ 'obligatoire' ] ifFalse: [ 'facultatif' ].
    (self
        confirm: 'Rendre « ' , aLabel , ' » ' , etat , ' ?'
        title: 'Ψ — ' , aLabel
        okLabel: 'Rendre ' , etat) ifFalse: [ ^ self ].
    [ self psiEngine setRequired: nouvelEtat ofDescription: aLabel ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiEditOptions: aLabel [
    "Ψ change les options d'un champ à choix."
    | desc texte options |
    desc := self psiEngine readDescription: aLabel.
    desc ifNil: [ ^ self ].
    texte := self
        ask: 'Options (A, B, C)'
        title: 'Ψ — Options de « ' , aLabel , ' »'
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
    "⑬ Ψ monte (-1) ou descend (1) le champ d'une place, et redessine."
    [ aStep < 0
        ifTrue: [ self psiEngine moveUp: aLabel ]
        ifFalse: [ self psiEngine moveDown: aLabel ] ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiHide: aLabel [
    "⑭ Ψ masque le champ, et redessine ; un champ obligatoire est refusé."
    [ self psiEngine hide: aLabel ]
        on: Error
        do: [ :err | ^ self tell: err messageText title: 'Ψ refusé' ].
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiShow [
    "⑭ Ψ réaffiche un champ masqué, choisi dans la liste."
    | labels label |
    labels := self psiEngine hiddenLabels.
    labels ifEmpty: [ ^ self tell: 'Aucun champ masqué.' title: 'Afficher un champ' ].
    label := self choose: 'Champ' title: 'Afficher un champ masqué' from: labels initial: labels first okLabel: 'Afficher'.
    label ifNil: [ ^ self ].
    self psiEngine show: label.
    self updateInterface.
]

{ #category : 'psi' }
AXPLFormApp >> runPsiUndo [
    "↶ Montre la modification Ψ qui va être défaite, puis l'annule."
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
    "Annule la dernière intercession Ψ et redessine le formulaire au
    niveau courant. Renvoie le texte de la modification annulée."
    | change |
    change := self psiEngine undoLast.
    self updateInterface.
    ^ change
]

{ #category : 'psi' }
AXPLFormApp >> runPsiRemoveField: aLabel [
    "⑥ Ψ retire un champ entier du metaContainer."
    (self
        confirm: 'Supprimer le champ « ' , aLabel , ' » ?'
        title: 'Ψ — Supprimer'
        okLabel: 'Supprimer') ifFalse: [ ^ self ].
    self psiEngine removeField: aLabel.
    self updateInterface.
]

{ #category : 'updating' }
AXPLFormApp >> canSave [
    "Valide chaque champ du metaContainer (règles réelles de SimpleRene :
    beRequired, bePositive, conditions personnalisées...) avant de confirmer
    l'enregistrement. Les valeurs sont déjà sur targetObject au fil de la
    saisie (cf. AXPLSpecVisitor) ; si toutes sont valides, le dossier
    (valeurs + modifications Ψ) peut être écrit dans un fichier STON.
    Sinon, l'utilisateur est prévenu et la réponse est false."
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
    "⑧ La liste des champs invalides. Un champ invalide que l'utilisateur
    ne voit pas (cas d'un ancien dossier : champ obligatoire caché à ce
    niveau) est signalé comme masqué, avec la raison et ce qu'en dit la
    trace : sans cela, il ne saurait pas quoi corriger."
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
                        ' — masqué dans « ' , context label , ' » ('
                            , (context reasonForHiding: d)
                            , (story ifNil: [ '' ] ifNotNil: [ ', ' , story ])
                            , ') : affichez-le pour le remplir' ])
                , String cr ]
]

{ #category : 'actions' }
AXPLFormApp >> save [
    "Fichier ▸ Enregistrer : écrit dans le dossier ouvert sans rien
    demander ; le nom n'est demandé que la première fois."
    self canSave ifFalse: [ ^ self ].
    currentDossierName ifNil: [ ^ self runSaveDossierAs ].
    self writeDossierNamed: currentDossierName
]

{ #category : 'actions' }
AXPLFormApp >> saveAs [
    "Fichier ▸ Enregistrer sous… : demande toujours un nom."
    self canSave ifTrue: [ self runSaveDossierAs ]
]

{ #category : 'updating' }
AXPLFormApp >> showHiddenFieldsExplanation: aCollectionOfDescriptions [
    "② Explique en un seul écran pourquoi chaque champ masqué ne s'affiche
    pas au niveau courant, au lieu d'un bouton par champ."
    ^ self
        tell: (self hiddenFieldsExplanationText: aCollectionOfDescriptions)
        title: 'Champs masqués'
]

{ #category : 'updating' }
AXPLFormApp >> hiddenFieldsExplanationText: aCollectionOfDescriptions [
    "Pour chaque champ masqué : le niveau qui le débloque (la vraie raison
    du masquage), puis ce qu'il signifie à ce niveau-là. Avant, seule la
    signification au niveau courant était donnée — elle ne disait pas
    pourquoi le champ était caché ni comment le voir."
    "La raison vient du contexte qui masque le champ (niveau
    insuffisant, ou champ facultatif en « obligatoires seulement »)."
    "⑦ Puis ce que la trace en dit : depuis quand et pourquoi il est masqué
    (« masqué depuis le … car son niveau est passé de Simple à Expert »)."
    | context |
    context := self currentContext.
    ^ aCollectionOfDescriptions
        inject: 'Champs masqués — ' , context label , ' :' , String cr
        into: [ :acc :d |
            | required expl story |
            required := AXPLFormBuilder requiredLevelFor: d.
            expl := d commentFor: required.
            story := self hidingStoryOf: d in: context.
            acc , '- ' , d label , ' — ' , (context reasonForHiding: d)
                , (story ifNil: [ '' ] ifNotNil: [ ' (' , story , ')' ])
                , (expl isEmpty ifTrue: [ '' ] ifFalse: [ ' : ' , expl ])
                , String cr ]
]

{ #category : 'updating' }
AXPLFormApp >> hidingStoryOf: aDescription in: aContext [
    "⑦ Ce que la trace dit du masquage de ce champ dans ce contexte, ou nil
    s'il est masqué depuis sa déclaration. Masqué par le niveau : le
    dernier changement de niveau (ou sa création par Ψ). Masqué parce que
    facultatif : depuis quand il l'est."
    | level |
    aDescription isHiddenByPsi ifTrue: [ ^ self psiEngine hiddenByPsiSinceText: aDescription ].
    level := aContext explanationLevel.
    (level notNil and: [ ((AXPLContext level: level) accepts: aDescription) not ])
        ifTrue: [ ^ self psiEngine hiddenSinceText: aDescription atLevel: level ].
    ^ self psiEngine optionalSinceText: aDescription
]

{ #category : 'updating' }
AXPLFormApp >> invalidFields [
    "Les champs dont la valeur actuelle ne respecte pas les règles de
    SimpleRene (beRequired, bePositive, conditions personnalisées)."
    ^ self metaContainer children
        reject: [ :d | d isSatisfiedBy: (d read: targetObject) ]
]

{ #category : 'psi' }
AXPLFormApp >> parseOptions: aString [
    "'A, B ,AB' → #('A' 'B' 'AB') : options d'un champ Choix créé par Ψ."
    ^ (((aString substrings: ',') collect: [ :each | each trimBoth ])
        reject: [ :each | each isEmpty ]) asArray
]

{ #category : 'accessing' }
AXPLFormApp >> showTrace [
    "Affiche le log Ψ horodaté et l'exporte aussi vers un fichier texte,
    pour garder une trace consultable en dehors de l'image Pharo."
    "Chaque ligne est recalculée à partir des événements : texte court,
    phrase datée et auteur."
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
    "Adapte la hauteur de la fenêtre au nombre de champs réellement
    affichés à ce niveau, au lieu d'une hauteur fixe qui laisse un grand
    vide en Simple/Base et déborde à peine en Expert."
    "Corrigé : on appelait `self window extent:`, qui n'est que
    SpPresenter >> extent: (^ extent := aPoint) — la valeur était
    mémorisée mais la fenêtre déjà ouverte ne bougeait jamais.
    SpWindowPresenter >> resize: passe par l'adaptateur Morphic et
    redimensionne réellement la fenêtre (ou attend qu'elle s'ouvre)."
    self window ifNotNil: [ :w |
        w resize: self class windowWidth @ ((self desiredHeightFor: visibleFieldCount hiddenButtonShown: hasHiddenButton)
            min: self maxWindowHeight) ].
]

{ #category : 'layout' }
AXPLFormApp >> desiredHeightFor: visibleFieldCount hiddenButtonShown: hasHiddenButton [
    "33 = hauteur d'une ligne de champ (≈25) + espacement du visiteur (8) ;
    85 = barre de titre, ligne du message, marge du formulaire (10),
    espacements et bordures (les
    boutons et le niveau sont dans la barre d'outils, comptée dans
    menuBarHeight) — mesurés sur une vraie fenêtre. L'ancienne
    estimation (41 et 270) laissait un grand vide sous les champs."
    ^ (self formHeightFor: visibleFieldCount)
        + (hasHiddenButton ifTrue: [ self class hiddenButtonHeight ] ifFalse: [ 0 ])
        + self class windowChromeHeight
        max: 300
]

{ #category : 'layout' }
AXPLFormApp >> maxWindowHeight [
    "Jamais plus haut que l'écran Pharo : sinon le bas du formulaire
    passe sous le bord de l'écran. Au-delà, la zone
    du formulaire défile (cf. defaultLayout)."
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

    "① Filtrage adaptatif (A), par le contexte courant :
    le niveau, éventuellement combiné à « obligatoires seulement »."
    context := self currentContext.
    visibleDescs := framework visibleFieldsIn: context.

    "Titre contextuel ; les nouveaux widgets affichent les valeurs de
    l'objet, donc aucune saisie refusée en attente."
    pendingErrors := Dictionary new.
    "Directement : showStatus: réajusterait la fenêtre sur l'ancien formulaire."
    statusLabel label: ''; visible: false.
    self refreshWindowTitle.


    "⑦ Génération des widgets (L) par Spec-Form : la grille label / champ
    est dessinée par Spec-Form (pharo-spec/Spec-Form), alimentée par AXΨL."
    formPresenter := AXPLSpecFormPresenter
        on: framework
        level: level
        fields: visibleDescs
        owner: self
        validationHandler: [ :desc :message | self validationOf: desc changedTo: message ].
    "Clic droit et raccourcis sur chaque champ, avec les
    commandes générées depuis sa description."
    self installFieldActions: visibleDescs.
    "Hauteur explicite : ajouté avec expand: false, le formulaire Spec-Form
    ne recevait que sa hauteur « naturelle », celle d'UNE ligne de la
    grille — seul le premier champ (Nom) était visible. Constaté dans une
    vraie image."
    hidden := framework hiddenFieldsIn: context.

    "On remplace la zone sous la liste des niveaux (bodyContainer layout:,
    un ObservableSlot que Spec2 reconstruit seul) au lieu d'appeler
    self update : cette reconstruction de toute la fenêtre, marquée
    obsolète par Spec2, recréait aussi la liste des niveaux — qui,
    démarrant sans sélection, effaçait alors le niveau qu'on venait de
    choisir (SpMorphicDropListAdapter>>verifyInitialStatus).
    La fenêtre prend sa taille finale AVANT la construction du nouveau
    formulaire : la zone défilante (GeneralScrollPaneMorph) étire son
    contenu (spaceFill) à la taille qu'elle a au moment de la
    construction. Construit dans la fenêtre encore haute d'Expert, le
    formulaire Simple gardait cette hauteur une fois la fenêtre réduite
    — d'où des barres de défilement en revenant à Simple, jamais en
    partant de l'écran neutre (la fenêtre y grandit au lieu de rétrécir)."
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
    "Le formulaire, d'une hauteur fixe (sans quoi Spec ne lui donne que
    celle d'UNE ligne de la grille), puis le bouton des champs masqués."
    | layout |
    layout := SpBoxLayout newVertical
        spacing: 8;
        add: formPresenter
            withConstraints: [ :c | c height: aFormHeight; expand: false ];
        yourself.
    "② Champs masqués avec explication (X) — un seul bouton groupé plutôt
    qu'un par champ, pour ne pas noyer les champs visibles."
    hiddenDescriptions notEmpty ifTrue: [
        layout add: (self newButton
            icon: (self iconNamed: #help);
            label: hiddenDescriptions size printString , ' champ(s) masqué(s) dans ce contexte — pourquoi ?';
            action: [ self showHiddenFieldsExplanation: hiddenDescriptions ])
            expand: false ].
    ^ layout
]

{ #category : 'layout' }
AXPLFormApp >> fitWindowToForm: hiddenDescriptions [
    "La taille des lignes dépend de l'ordinateur (police, thème) : 24
    pixels ici, 30 sur d'autres. Le formulaire est d'abord construit avec
    une hauteur généreuse ; on MESURE ensuite où finit sa dernière ligne,
    puis le formulaire et la fenêtre prennent exactement cette hauteur,
    avec une marge de margin pixels sous le dernier élément."
    | win form top bottom measured buttonPart below height |
    (self window notNil and: [ self window isOpen ]) ifFalse: [ ^ self ].
    (formPresenter notNil and: [ formPresenter adapter notNil ]) ifFalse: [ ^ self ].
    win := self window adapter widget.
    "Une ligne d'état qui vient d'apparaître ne déplace le formulaire
    qu'au prochain calcul de la disposition : on le demande avant de
    mesurer."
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
    "Sous le formulaire : la marge du bas (le bord de la fenêtre la
    recouvre de 2 pixels, mesuré). Pas mesurée sur bodyContainer ni sur
    le contenu de la fenêtre : ils débordent d'autant quand le formulaire
    vient d'être poussé vers le bas, et la fenêtre ne grandissait pas."
    below := self class margin - 2.
    height := (top - win top) + measured + buttonPart + below.
    formContainer layout: (self formLayoutHeight: measured hidden: hiddenDescriptions).
    self window resize: self class windowWidth @ (height min: self maxWindowHeight).
    "Plus haut que l'écran une fois mesuré : la fenêtre s'arrête au bord
    de l'écran et le formulaire défile (la fenêtre est réduite AVANT de
    construire la zone défilante, cf. updateInterface)."
    (height > self maxWindowHeight and: [ formScrolls ~= true ]) ifTrue: [
        formScrolls := true.
        bodyContainer layout: (self formBodyLayoutScrollable: true) ]
]

{ #category : 'updating' }
AXPLFormApp >> showStatus: aString [
    "La ligne de message, sous les menus : cachée quand il n'y a rien à
    dire, pour ne pas laisser une bande vide au-dessus du formulaire.
    Quand elle apparaît ou disparaît, le formulaire se déplace : la
    fenêtre est réajustée, sinon le dernier champ était coupé."
    | wasVisible |
    wasVisible := statusLabel isVisible.
    statusLabel label: aString.
    statusLabel visible: aString notEmpty.
    (wasVisible ~= aString notEmpty and: [ formPresenter notNil ])
        ifTrue: [ self fitWindowToForm: (displayedHidden ifNil: [ #() ]) ]
]

{ #category : 'updating' }
AXPLFormApp >> windowTitle [
    "« ClientHopital — AXΨL · Expert — patient1 » : le titre dit toujours
    le niveau et le dossier ouvert."
    | title |
    targetObject ifNil: [ ^ 'Framework {A,X,Ψ,L}' ].
    title := targetObject class name , ' — AXΨL'.
    levelDropList selectedItem ifNotNil: [ :level |
        title := title , ' · ' , level asString capitalized ].
    currentDossierName ifNotNil: [ :name | title := title , ' — ' , name ].
    ^ title
]

{ #category : 'updating' }
AXPLFormApp >> refreshWindowTitle [
    self window ifNotNil: [ :w | w title: self windowTitle ]
]

{ #category : 'accessing' }
AXPLFormApp >> pendingErrors [
    "Champs dont l'écran montre une saisie refusée : label -> message de
    SimpleRene. L'objet garde alors son ancienne valeur ; tant que ce
    dictionnaire n'est pas vide, Enregistrer refuse."
    ^ pendingErrors ifNil: [ pendingErrors := Dictionary new ]
]

{ #category : 'updating' }
AXPLFormApp >> validationOf: aDescription changedTo: messageOrNil [
    "Appelé par le visiteur à chaque saisie. En haut de la fenêtre, un
    message COURT : le message complet de SimpleRene, parfois long,
    élargissait tout le formulaire au-delà de la fenêtre. Il reste dans
    l'infobulle du champ et dans le refus d'Enregistrer. Une saisie
    corrigée retire l'erreur."
    messageOrNil
        ifNil: [ self pendingErrors removeKey: aDescription label ifAbsent: [ ] ]
        ifNotNil: [ self pendingErrors at: aDescription label put: messageOrNil ].
    self showStatus: (messageOrNil
        ifNil: [
            self pendingErrors
                ifEmpty: [ '' ]
                ifNotEmpty: [ :errors | '⚠ ' , errors size printString , ' saisie(s) refusée(s)' ] ]
        ifNotNil: [ '⚠ ' , aDescription label , ' : saisie refusée — survolez le champ' ])
]

{ #category : 'dossiers' }
AXPLFormApp >> dossiersDirectory [
    "💾 Où sont rangés les dossiers ; modifiable (tests : système de
    fichiers en mémoire)."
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
    "Noms des dossiers enregistrés, triés."
    self dossiersDirectory exists ifFalse: [ ^ #() ].
    ^ ((self dossiersDirectory files select: [ :f | f extension = 'ston' ])
        collect: [ :f | f basenameWithoutExtension ]) asSortedCollection asArray
]

{ #category : 'dossiers' }
AXPLFormApp >> dossierFileNamed: aName [
    "Un nom simple, jamais un chemin : le dossier reste dans dossiersDirectory."
    | name |
    name := aName trimBoth.
    (name isEmpty or: [ name includesAny: '/\:' ]) ifTrue: [
        Error signal: 'Nom de dossier invalide : « ' , aName , ' » (pas de / \ : ni nom vide).' ].
    ^ self dossiersDirectory / (name , '.ston')
]

{ #category : 'dossiers' }
AXPLFormApp >> customizationFile [
    "💾 La personnalisation du formulaire, commune aux dossiers de cette classe."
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
    "Couche 2 sur un formulaire neuf : la personnalisation enregistrée, s'il
    y en a une. Un formulaire déjà modifié (scénario, script) est laissé tel quel."
    framework psiEngine events ifNotEmpty: [ ^ self ].
    self savedCustomizationString ifNotNil: [ :customization |
        framework := AXPLFramework for: targetObject customization: customization ]
]

{ #category : 'dossiers' }
AXPLFormApp >> open [
    "La fenêtre s'ouvre sur le formulaire personnalisé."
    self loadSavedCustomization.
    ^ super open
]

{ #category : 'dossiers' }
AXPLFormApp >> customizationChangedElsewhere [
    "Vrai si la personnalisation enregistrée contient des modifications que
    ce formulaire n'a pas : une autre fenêtre l'a changée après qu'on l'a
    chargée. L'écraser les perdrait."
    | saved mine |
    self savedCustomizationString ifNil: [ ^ false ].
    saved := ((AXPLFramework parse: self savedCustomizationString) at: #events ifAbsent: [ #() ]) asArray.
    mine := framework psiEngine events.
    saved size > mine size ifTrue: [ ^ true ].
    ^ saved ~= (mine first: saved size)
]

{ #category : 'dossiers' }
AXPLFormApp >> saveDossierAs: aName [
    "💾 Écrit la personnalisation du formulaire, puis le dossier (ses
    valeurs), et s'en souvient comme dossier ouvert. Renvoie le dossier."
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
    "💾 Remplace l'objet et le formulaire par ceux du dossier, dans l'ordre
    des couches : modèle du concepteur, personnalisation, valeurs. Un ancien
    dossier (tout en un fichier) est repris ; le niveau choisi est conservé
    et le formulaire redessiné."
    | loaded |
    loaded := AXPLFramework
        fromDossierString: (self dossierFileNamed: aName) contents
        customization: self savedCustomizationString.
    framework := loaded.
    targetObject := loaded targetObject.
    currentDossierName := aName trimBoth.
    levelDropList selectedItem
        ifNil: [ self showStatus: 'Dossier « ' , currentDossierName , ' » ouvert — choisissez un niveau.' ]
        ifNotNil: [ self updateInterface ].
    (self openingNoteFor: loaded) ifNotNil: [ :note | self showStatus: note ]
]

{ #category : 'dossiers' }
AXPLFormApp >> openingNoteFor: aFramework [
    "Ce qu'il faut dire à l'ouverture : ancien dossier repris, valeurs sans champ."
    | parts |
    parts := OrderedCollection new.
    aFramework isMigrated ifTrue: [
        parts add: 'Ancien dossier repris : il sera enregistré en deux fichiers (personnalisation et valeurs)' ].
    aFramework notCarriedLabels ifNotEmpty: [ :labels |
        parts add: 'valeurs non reprises, faute de champ : ' , (', ' join: labels) ].
    parts ifEmpty: [ ^ nil ].
    ^ 'Dossier « ' , currentDossierName , ' » — ' , ('. ' join: parts) , '.'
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
	"Les commandes sont des CmCommand (Commander2) ; Spec en fait la barre de
	menus. Le groupe Champs est généré depuis les descriptions affichées."
	rootCommandGroup register: (self buildMenuBarGroupWith: anAXPLFormApp)
]

{ #category : 'commands' }
AXPLFormApp class >> buildFieldsGroupWith: anAXPLFormApp [
	"Un sous-menu par champ affiché, rempli par les commandes que
	AXPLFieldCommand génère pour sa description."
	| group |
	group := (CmCommandGroup named: 'Champs') asSpecGroup.
	group description: 'Commandes générées depuis les descriptions des champs affichés.'.
	anAXPLFormApp displayedFields do: [ :description |
		group register: (self buildFieldGroupFor: description with: anAXPLFormApp) ].
	"Sans niveau, aucun champ : une entrée grisée l'explique. Un menu
	vide ferait planter Pharo à l'ouverture (SubscriptOutOfBounds)."
	group entries ifEmpty: [ group register: AXPLNoFieldCommand forSpec ].
	^ group
]

{ #category : 'commands' }
AXPLFormApp class >> buildFieldGroupFor: aDescription with: anAXPLFormApp [
	"Les commandes d'UN champ, générées depuis sa description : le même
	groupe sert au menu Champs et au clic droit sur le champ. Les
	commandes Ψ n'y sont qu'au niveau le plus privilégié."
	| group |
	group := (CmCommandGroup named: aDescription label) asSpecGroup.
	((AXPLFieldCommand commandsFor: aDescription)
		select: [ :command | anAXPLFormApp shows: command class ])
		do: [ :command | group register: command asSpecCommand ].
	^ group
]

{ #category : 'commands' }
AXPLFormApp class >> section: aName with: aCollectionOfCommandClasses [
	"Une partie d'un menu : Spec la sépare des autres par un trait."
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
	"Fichier, Champs, Ψ (niveau le plus privilégié seulement), Aide.
	beDisplayedAsGroup : sinon Spec affiche ce groupe comme UN menu
	« Menu » contenant les autres (constaté par la CI)."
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
	"Donne la fenêtre comme contexte à toutes les commandes du groupe
	(ce que Spec fait pour rootCommandsGroup)."
	^ SpRecursiveContextSetter visit: aCommandOrGroup toSetContext: self
]

{ #category : 'commands' }
AXPLFormApp >> commandNamed: aName [
	"La commande de ce nom dans les menus, où qu'elle soit (un menu peut
	être fait de parties séparées par un trait), ou nil."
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
	"Le groupe « Menu » : les commandes de la barre de menus."
	^ self rootCommandsGroup / 'Menu'
]

{ #category : 'commands' }
AXPLFormApp >> fieldActionsFor: aDescription [
	"Les commandes du champ, pour son clic droit et ses raccourcis."
	^ self withThisContext: (self class buildFieldGroupFor: aDescription with: self)
]

{ #category : 'commands' }
AXPLFormApp >> installFieldActions: aCollectionOfDescriptions [
	"Spec construit le menu du clic droit et les raccourcis de chaque champ
	avec ses commandes (actions:) : sur le label et sur le champ de saisie.
	Un LabelMorph ne réagit pas seul au clic droit, d'où l'écoute du
	bouton ; le menu est ouvert par openWithSpecAtPointer, car le chemin
	générique de Spec (showContextMenu) plante pour un label dans Pharo 13
	(MenuMorph ne comprend pas #open) — constaté sur une vraie fenêtre."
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
	"Le groupe de commandes du clic droit sur le champ de ce label (nil
	s'il n'est pas affiché)."
	formPresenter ifNil: [ ^ nil ].
	^ (formPresenter labelFor: aLabel) ifNotNil: [ :label | label actions ]
]

{ #category : 'commands' }
AXPLFormApp >> windowActionsGroup [
	"Les commandes Fichier, Ψ et Aide : Spec en installe les raccourcis clavier
	dans la fenêtre."
	^ self withThisContext: ((CmCommandGroup named: 'Fenêtre') asSpecGroup
		register: (self class buildFileGroupWith: self);
		register: (self class buildPsiGroupWith: self);
		register: (self class buildHelpGroupWith: self);
		yourself)
]

{ #category : 'testing' }
AXPLFormApp >> shows: aCommandClass [
	"Les commandes Ψ ne sont montrées qu'au niveau le plus privilégié :
	ailleurs elles sont cachées, pas grisées."
	^ aCommandClass isPsi not or: [ self isPsiAvailable ]
]

{ #category : 'commands' }
AXPLFormApp >> displayedFields [
	"Les descriptions des champs affichés dans le contexte courant."
	framework ifNil: [ ^ #() ].
	^ self currentContext
		ifNil: [ #() ]
		ifNotNil: [ :context | framework visibleFieldsIn: context ]
]

{ #category : 'testing' }
AXPLFormApp >> isPsiAvailable [
	"Ψ est réservé au niveau le plus privilégié."
	^ levelDropList selectedItem = AXPLFormBuilder mostPrivilegedLevel
]

{ #category : 'accessing' }
AXPLFormApp >> menuBar [
	"La barre de menus (SpMenuBarPresenter), construite depuis les commandes."
	^ menuBar
]

{ #category : 'commands' }
AXPLFormApp >> refreshMenuBar [
	"Les menus suivent le formulaire : ils sont reconstruits depuis les
	commandes à chaque changement (niveau, contexte, Ψ)."
	menuBar := (self rootCommandsGroup / 'Menu') asMenuBarPresenter.
	menuContainer layout: (SpBoxLayout newVertical
		add: menuBar;
		yourself).
	self fitMenuRow
]
