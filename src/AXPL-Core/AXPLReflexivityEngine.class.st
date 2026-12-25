"
Moteur de réflexivité Ψ d'AXPL : le formulaire peut s'observer et se
modifier lui-même pendant que l'application tourne, sans recompiler ni
redémarrer. Il agit sur le metaContainer (les descriptions SimpleRene du
formulaire), jamais sur le code de la classe métier. Une instance par
formulaire, créée par AXPLFramework (framework psiEngine).

API, en trois familles (catégories de méthodes du même nom) :

INTROSPECTION ③ — lire le méta-modèle
  fields, labels                       les champs du formulaire
  readDescription: aLabel              la description SimpleRene d'un champ (ou nil)
  descriptionWithId: anId              la même, par son identifiant fixe #axplId
  levelOf: / typeOf: aLabel            son niveau, sa classe de description
  explanationOf: aLabel forLevel: aLvl son explication ② à ce niveau
  psiCreatedLabels                     les champs créés à l'exécution par Ψ

INTERCESSION ④⑤⑥⑨ — modifier le méta-modèle à l'exécution
  createField:type:level:explanation:                  ⑥ nouveau champ (Texte, Nombre, Booléen, Date…)
  createSelectionField:options:level:explanation:      ⑥ nouveau champ à choix
  removeField:                                         ⑥ retirer un champ
  relabelDescription:to:                               ④ renommer (les explications sont gardées)
  setLevel:ofDescription:                              ⑨ changer le niveau qui voit le champ
  setRequired:ofDescription:                           rendre un champ obligatoire ou facultatif
  setOptions:ofDescription:                            changer les options d'un champ à choix
  moveUp: / moveDown: aLabel                           ⑬ réordonner : monter ou descendre d'une place
  hide: / show: aLabel                                 ⑭ masquer un champ facultatif, puis le réafficher
  updateExplanation:forLevel:with: / updateExplanation:with:   ⑤② changer l'explication
Garanties : niveau inconnu refusé, label en double refusé, champ inconnu
sans effet ; un champ obligatoire n'est jamais caché aux niveaux
inférieurs (AXPLRefusal, avec la raison) ; un champ créé n'a pas de
variable d'instance, sa valeur vit dans le dictionnaire #properties de
l'objet (SRPluggableAccessor).

HISTOIRE [t] ↶ 💾 — garder la trace, annuler, rejouer
Une seule source : la liste des événements (events). Chaque modification
y est un Dictionary de données pures : #op, #seq (son numéro), #id (le
champ, par son #axplId), #label, #old et #new (ancienne et nouvelle
valeur), #at (DateAndTime) et #author. Une annulation est un événement
#undo qui désigne le #seq qu'elle défait. Tout le reste en est calculé :
  traceLog                             date → texte court de chaque événement
  sentenceFor: anEvent                 la phrase d'un événement (« renommé de X en Y le … »)
  historyOf: anId                      les modifications encore actives d'un champ, dans l'ordre
  canUndo, lastUndoableChange, undoLast   annuler, de la plus récente à la plus ancienne
  changes, replayChanges:              les modifications actives, pour leur rejeu
  events, restoreEvents:               toute l'histoire, pour la sauvegarde (format 2)
  restoreChanges:legacyTrace:          relit une sauvegarde au format 1

Scénario complet : AXPLReflexiveScenario (package AXPL-Scenarios).
"
Class {
	#name : 'AXPLReflexivityEngine',
	#superclass : 'Object',
	#instVars : [
		'metaContainer',
		'events',
		'undoLog',
		'nextKeyId',
		'lastSeq',
		'author',
		'clock',
		'replaying'
	],
	#category : 'AXPL-Core',
	#package : 'AXPL-Core'
}

{ #category : 'formatting' }
AXPLReflexivityEngine class >> formatDate: aDateAndTimeOrNil [
	"⑤ La seule façon d'écrire une date dans les phrases : « le 14/03/2027
	à 09:05 ». Une modification relue d'une sauvegarde au format 1 n'a pas
	de date : on le dit plutôt que d'en inventer une."
	aDateAndTimeOrNil ifNil: [ ^ 'à une date inconnue' ].
	^ String streamContents: [ :s |
		s nextPutAll: 'le '.
		aDateAndTimeOrNil dayOfMonth printOn: s base: 10 nDigits: 2.
		s nextPut: $/.
		aDateAndTimeOrNil month printOn: s base: 10 nDigits: 2.
		s nextPut: $/; print: aDateAndTimeOrNil year; nextPutAll: ' à '.
		aDateAndTimeOrNil hour printOn: s base: 10 nDigits: 2.
		s nextPut: $:.
		aDateAndTimeOrNil minute printOn: s base: 10 nDigits: 2 ]
]

{ #category : 'formatting' }
AXPLReflexivityEngine class >> levelName: aLevel [
	"Simple, Base, Expert… tel que l'utilisateur le lit."
	^ aLevel ifNil: [ '?' ] ifNotNil: [ aLevel asString capitalized ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> accessorFor: aKey [
    "Lit/écrit dans le dictionnaire #properties de l'objet cible plutôt que
    dans une variable d'instance figée — c'est ce qui permet à Ψ de créer
    un champ que la classe métier n'a jamais déclaré."
    ^ SRPluggableAccessor
        read: [ :model | model properties at: aKey ifAbsent: [ nil ] ]
        write: [ :model :value | model properties at: aKey put: value ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> accessorKeyFor: aLabel [
    "Dérive une clé stable pour #properties à partir d'un label libre.
    Le compteur garantit l'unicité même si deux champs créés dans la même
    session partagent le même label. Au rejeu, la clé d'origine, gardée
    dans l'événement (#id), est reprise telle quelle."
    | cleaned |
    (replaying ifNotNil: [ :saved | saved at: #id ifAbsent: [ nil ] ]) ifNotNil: [ :savedKey |
        self noteKeyInUse: savedKey.
        ^ savedKey asSymbol ].
    cleaned := (aLabel select: [ :c | c isLetter or: [ c isDigit ] ]) asLowercase.
    cleaned isEmpty ifTrue: [ cleaned := 'champ' ].
    [ nextKeyId := nextKeyId + 1.
      (self descriptionWithId: (cleaned , nextKeyId printString) asSymbol) notNil ] whileTrue.
    ^ (cleaned , nextKeyId printString) asSymbol
]

{ #category : 'private' }
AXPLReflexivityEngine >> noteKeyInUse: aKey [
    "Une clé rejouée (note3) : les prochains champs créés iront au-delà."
    | key index |
    key := aKey asString.
    index := key size.
    [ index > 0 and: [ (key at: index) isDigit ] ] whileTrue: [ index := index - 1 ].
    index < key size ifTrue: [
        nextKeyId := nextKeyId max: (key copyFrom: index + 1 to: key size) asNumber ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> assertLabelAvailable: aLabel [
    "readDescription: fait un detect: qui ne renvoie que le PREMIER champ
    trouvé — un doublon de label rendrait le second champ inaccessible à
    relabelDescription:/removeField:. On refuse la création plutôt que de
    laisser ce piège silencieux se produire."
    (self readDescription: aLabel) ifNotNil: [
        Error signal: 'Un champ "' , aLabel , '" existe déjà.' ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> assertValidLevel: aLevel [
    "Un niveau inconnu (#inconnu, faute de frappe, chaîne reçue du web...)
    rendrait le champ invisible à tous les niveaux sauf #expert, sans
    aucune erreur : on refuse plutôt que de le cacher silencieusement."
    (AXPLFormBuilder levels includes: aLevel) ifFalse: [
        Error signal: 'Niveau invalide : ' , aLevel printString ,
            ' (attendu l''un de ' , AXPLFormBuilder levels printString , ')' ]
]

{ #category : 'rules' }
AXPLReflexivityEngine >> levelsBelow: aLevel [
    "Les niveaux qui ne voient pas un champ placé à aLevel."
    | levels index |
    levels := AXPLFormBuilder levels.
    index := levels indexOf: aLevel.
    index = 0 ifTrue: [ ^ levels allButLast ].
    ^ levels first: index - 1
]

{ #category : 'rules' }
AXPLReflexivityEngine >> namesOfLevels: aCollection [
    "#(#simple #base) → 'Simple et Base'."
    | names |
    names := aCollection collect: [ :each | self class levelName: each ].
    names size <= 1 ifTrue: [ ^ ', ' join: names ].
    ^ (', ' join: names allButLast) , ' et ' , names last
]

{ #category : 'rules' }
AXPLReflexivityEngine >> refusalToMove: aDescription to: aLevel [
    "⑧ La raison pour laquelle ce changement de niveau est refusé, ou nil.
    Un champ obligatoire caché à un niveau empêcherait ce niveau
    d'enregistrer : il doit rester visible au niveau le plus bas."
    | below |
    aDescription isRequired ifFalse: [ ^ nil ].
    below := self levelsBelow: aLevel.
    below ifEmpty: [ ^ nil ].
    ^ 'Impossible de passer « ' , aDescription label , ' » au niveau '
        , (self class levelName: aLevel) , ' : ce champ est obligatoire, et '
        , (below size = 1 ifTrue: [ 'le niveau ' ] ifFalse: [ 'les niveaux ' ])
        , (self namesOfLevels: below)
        , (below size = 1 ifTrue: [ ' ne le verrait plus, donc ne pourrait' ] ifFalse: [ ' ne le verraient plus, donc ne pourraient' ])
        , ' plus enregistrer. Rendez-le d''abord facultatif.'
]

{ #category : 'rules' }
AXPLReflexivityEngine >> refusalToRequire: aDescription [
    "⑧ La raison pour laquelle on ne peut pas rendre ce champ obligatoire,
    ou nil : un niveau qui ne le voit pas ne pourrait plus enregistrer."
    | level below |
    aDescription isHiddenByPsi ifTrue: [
        ^ 'Impossible de rendre « ' , aDescription label , ' » obligatoire : il est masqué, et on ne pourrait plus '
            , 'le remplir avant d''enregistrer. Affichez-le d''abord.' ].
    level := AXPLFormBuilder requiredLevelFor: aDescription.
    below := self levelsBelow: level.
    below ifEmpty: [ ^ nil ].
    ^ 'Impossible de rendre « ' , aDescription label , ' » obligatoire : il n''est visible qu''à partir du niveau '
        , (self class levelName: level) , ', et '
        , (below size = 1 ifTrue: [ 'le niveau ' ] ifFalse: [ 'les niveaux ' ])
        , (self namesOfLevels: below)
        , (below size = 1 ifTrue: [ ' ne pourrait' ] ifFalse: [ ' ne pourraient' ])
        , ' plus enregistrer sans le voir. Passez-le d''abord au niveau '
        , (self class levelName: AXPLFormBuilder levels first) , '.'
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> createField: aLabel type: aDescriptionClass level: aLevel [
    "⑥ Crée un nouveau champ (String/Number/Boolean/Date) à l'exécution."
    ^ self createField: aLabel type: aDescriptionClass level: aLevel explanation: nil
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> createField: aLabel type: aDescriptionClass level: aLevel explanation: aTextOrNil [
    "⑥② Crée un nouveau champ (String/Number/Boolean/Date) à l'exécution,
    avec son explication dès la naissance : un champ créé par Ψ ne doit
    pas être le seul du formulaire à rester sans aide pour l'utilisateur."
    | desc |
    self assertValidLevel: aLevel.
    self assertLabelAvailable: aLabel.
    desc := aDescriptionClass new.
    ^ self register: desc labelled: aLabel level: aLevel explanation: aTextOrNil
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> createSelectionField: aLabel options: aCollection level: aLevel [
    "⑥ Crée un nouveau champ à choix (SRSingleOptionDescription) à l'exécution."
    ^ self createSelectionField: aLabel options: aCollection level: aLevel explanation: nil
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> createSelectionField: aLabel options: aCollection level: aLevel explanation: aTextOrNil [
    "⑥② Crée un nouveau champ à choix (SRSingleOptionDescription) à
    l'exécution, avec son explication."
    | desc |
    self assertValidLevel: aLevel.
    self assertLabelAvailable: aLabel.
    desc := SRSingleOptionDescription new options: aCollection; yourself.
    ^ self register: desc labelled: aLabel level: aLevel explanation: aTextOrNil
]

{ #category : 'private' }
AXPLReflexivityEngine >> register: aDescription labelled: aLabel level: aLevel explanation: aTextOrNil [
    "Partie commune aux créations ⑥ : accessor vers #properties, identifiant
    fixe (la même clé), niveau, position en fin de formulaire, explication ②
    éventuelle, trace [t]."
    | key |
    key := self accessorKeyFor: aLabel.
    aDescription
        label: aLabel;
        accessor: (self accessorFor: key);
        level: aLevel;
        priority: self nextPriority.
    aDescription axplId: key.
    aDescription axplExplanation: ((AXPLExplanation common: aTextOrNil)
        origin: #psi;
        yourself).
    metaContainer add: aDescription.
    self
        record: (self newChange: #create of: aDescription
            old: nil new: aLabel
            with: {
                #type -> aDescription class name.
                #level -> aLevel.
                #explanation -> aTextOrNil.
                #options -> ((aDescription isKindOf: SRSingleOptionDescription)
                    ifTrue: [ aDescription options asArray ]
                    ifFalse: [ nil ]) })
        undo: [ metaContainer remove: aDescription ].
    ^ aDescription
]

{ #category : 'initialization' }
AXPLReflexivityEngine >> initialize [
    super initialize.
    events := OrderedCollection new.
    undoLog := OrderedCollection new.
    nextKeyId := 0.
    lastSeq := 0
]

{ #category : 'private' }
AXPLReflexivityEngine >> nextPriority [
    "Place un nouveau champ après tous les champs existants."
    ^ (metaContainer children
        ifEmpty: [ 0 ]
        ifNotEmpty: [ :children | (children collect: [ :d | d priority ]) max ]) + 10
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> removeField: aLabel [
    "⑥ Retire un champ entier du metaContainer à l'exécution."
    | desc |
    desc := self readDescription: aLabel.
    desc ifNotNil: [
        metaContainer remove: desc.
        "Remis dans le container trié par priorité, le champ retrouve sa
        place, son accessor (donc sa valeur) et ses explications."
        self
            record: (self newChange: #remove of: desc old: aLabel new: nil with: #())
            undo: [ metaContainer add: desc ] ].
]

{ #category : 'accessing' }
AXPLReflexivityEngine >> metaContainer: aContainer [
    "Chaque champ reçoit son identifiant fixe #axplId, s'il ne l'a pas déjà."
    metaContainer := aContainer.
    metaContainer children do: [ :desc |
        desc axplId ifNil: [ desc axplId: (self declaredIdOf: desc) ] ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> declaredIdOf: aDescription [
    "② L'identifiant d'un champ déclaré dans descriptionForAXPL : le
    sélecteur de son accessor (#nom, #allergies…), qui ne change pas quand
    Ψ renomme le champ. À défaut, son label au moment de la déclaration."
    | accessor |
    accessor := aDescription accessor.
    ((accessor isKindOf: SRSelectorAccessor) and: [ accessor readSelector notNil ])
        ifTrue: [ ^ accessor readSelector asSymbol ].
    ^ aDescription label asSymbol
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> readDescription: aLabel [
    ^ metaContainer children
        detect: [ :d | d label = aLabel ]
        ifNone: [ nil ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> descriptionWithId: anId [
    "② Le champ par son identifiant fixe, quel que soit son label actuel."
    anId ifNil: [ ^ nil ].
    ^ metaContainer children
        detect: [ :d | d axplId = anId asSymbol ]
        ifNone: [ nil ]
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> relabelDescription: oldLabel to: newLabel [
    "④ Ne touche QU'AU label : les explications graduées par niveau (②)
    décrivent toujours le même champ et doivent survivre au renommage.
    L'identifiant #axplId ne change pas : l'histoire suit le champ."
    | desc |
    desc := self readDescription: oldLabel.
    desc ifNil: [ ^ self ].
    oldLabel = newLabel ifTrue: [ ^ self ].
    self assertLabelAvailable: newLabel.
    desc label: newLabel.
    self
        record: (self newChange: #relabel of: desc
            old: oldLabel new: newLabel
            with: { #label -> oldLabel. #from -> oldLabel. #to -> newLabel })
        undo: [ desc label: oldLabel ]
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> setLevel: aNewLevel ofDescription: aLabel [
    "⑨ Change le niveau qui voit le champ. ⑧ Refusé (AXPLRefusal, avec la
    raison) s'il cacherait un champ obligatoire aux niveaux inférieurs."
    | desc oldLevel |
    self assertValidLevel: aNewLevel.
    desc := self readDescription: aLabel.
    desc ifNil: [ ^ self ].
    oldLevel := desc level.
    oldLevel = aNewLevel ifTrue: [ ^ self ].
    replaying ifNil: [
        (self refusalToMove: desc to: aNewLevel) ifNotNil: [ :reason |
            ^ AXPLRefusal signal: reason ] ].
    desc level: aNewLevel.
    self
        record: (self newChange: #level of: desc old: oldLevel new: aNewLevel with: { #level -> aNewLevel })
        undo: [ desc level: oldLevel ]
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> setRequired: aBoolean ofDescription: aLabel [
    "Rend un champ obligatoire (true) ou facultatif (false) — la règle
    beRequired de SimpleRene, lue par la validation et par le contexte
    AXPLRequiredOnlyContext. Champ inconnu ou déjà dans cet état : sans
    effet ; sinon tracé, annulable et rejoué depuis une sauvegarde.
    ⑧ Refusé (AXPLRefusal) pour un champ que le niveau le plus bas ne voit pas."
    | desc oldValue |
    desc := self readDescription: aLabel.
    desc ifNil: [ ^ self ].
    oldValue := desc isRequired.
    oldValue = aBoolean ifTrue: [ ^ self ].
    (aBoolean and: [ replaying isNil ]) ifTrue: [
        (self refusalToRequire: desc) ifNotNil: [ :reason | ^ AXPLRefusal signal: reason ] ].
    desc required: aBoolean.
    self
        record: (self newChange: #required of: desc old: oldValue new: aBoolean with: { #required -> aBoolean })
        undo: [ desc required: oldValue ]
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> setOptions: aCollection ofDescription: aLabel [
    "Remplace les options d'un champ à choix (SROptionDescription de
    SimpleRene). Refusé pour un autre type de champ ou une liste vide ;
    champ inconnu sans effet ; tracé, annulable et rejoué."
    | desc options oldOptions |
    desc := self readDescription: aLabel.
    desc ifNil: [ ^ self ].
    (desc isKindOf: SROptionDescription) ifFalse: [
        Error signal: 'Le champ « ' , aLabel , ' » n''est pas un champ à choix.' ].
    options := aCollection asArray.
    options isEmpty ifTrue: [
        Error signal: 'Un champ à choix demande au moins une option.' ].
    oldOptions := desc options copy.
    desc options: options.
    self
        record: (self newChange: #options of: desc
            old: oldOptions asArray new: options copy
            with: { #options -> options copy })
        undo: [ desc options: oldOptions ]
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> moveUp: aLabel [
    "⑬ Monte le champ d'une place dans le formulaire (avant son voisin du
    dessus). Déjà en tête, ou champ inconnu : sans effet."
    ^ self move: aLabel by: -1
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> moveDown: aLabel [
    "⑬ Descend le champ d'une place (après son voisin du dessous)."
    ^ self move: aLabel by: 1
]

{ #category : 'testing' }
AXPLReflexivityEngine >> canMove: aLabel by: aStep [
    "Le champ existe et a un voisin dans cette direction."
    ^ (self neighborIndexOf: aLabel by: aStep) notNil
]

{ #category : 'private' }
AXPLReflexivityEngine >> neighborIndexOf: aLabel by: aStep [
    "La place du premier champ non masqué dans cette direction, ou nil : les
    champs masqués sont enjambés, pour que le déplacement se voie."
    | fields index |
    fields := self fields.
    index := fields indexOf: (self readDescription: aLabel).
    index = 0 ifTrue: [ ^ nil ].
    [ index := index + aStep.
    index between: 1 and: fields size ] whileTrue: [
        (fields at: index) isHiddenByPsi ifFalse: [ ^ index ] ].
    ^ nil
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> hide: aLabel [
    "⑭ Masque un champ à tous les niveaux, sans le retirer : sa valeur et
    son histoire restent. Champ inconnu ou déjà masqué : sans effet.
    ⑧ Refusé (AXPLRefusal) pour un champ obligatoire."
    | desc |
    desc := self readDescription: aLabel.
    (desc isNil or: [ desc isHiddenByPsi ]) ifTrue: [ ^ self ].
    (desc isRequired and: [ replaying isNil ]) ifTrue: [
        ^ AXPLRefusal signal: (self refusalToHide: desc) ].
    self setHidden: true of: desc as: #hide
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> show: aLabel [
    "⑭ Réaffiche un champ masqué. Champ inconnu ou visible : sans effet."
    | desc |
    desc := self readDescription: aLabel.
    (desc isNil or: [ desc isHiddenByPsi not ]) ifTrue: [ ^ self ].
    self setHidden: false of: desc as: #show
]

{ #category : 'private' }
AXPLReflexivityEngine >> setHidden: aBoolean of: aDescription as: anOp [
    aDescription hiddenByPsi: aBoolean.
    self
        record: (self newChange: anOp of: aDescription old: aBoolean not new: aBoolean with: #())
        undo: [ aDescription hiddenByPsi: aBoolean not ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> refusalToHide: aDescription [
    ^ 'Impossible de masquer « ' , aDescription label , ' » : ce champ est obligatoire, et on ne pourrait plus '
        , 'le remplir avant d''enregistrer. Rendez-le d''abord facultatif.'
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> hiddenLabels [
    "Les champs masqués à la demande, dans l'ordre du formulaire."
    ^ (self fields select: [ :each | each isHiddenByPsi ]) collect: [ :each | each label ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> hiddenByPsiSinceText: aDescription [
    "⑭ Pour un champ masqué à la demande : depuis quand et par qui, ou nil."
    | event |
    event := self lastActiveEventOf: aDescription ops: #( #hide ).
    event ifNil: [ ^ nil ].
    ^ (self sinceOf: event) , ' par ' , (event at: #author ifAbsent: [ 'inconnu' ])
]

{ #category : 'private' }
AXPLReflexivityEngine >> move: aLabel by: aStep [
    "Échange la place du champ avec celle de son voisin. L'ordre d'affichage
    est la priority des descriptions (SimpleRene) : on renumérote d'abord
    les champs de 10 en 10 dans l'ordre affiché (un champ créé par Ψ peut
    partager sa priorité avec un autre), puis on échange les deux. Tracé,
    annulable et rejoué comme les autres intercessions ; l'événement garde
    l'ancienne et la nouvelle place, et le voisin."
    | fields desc index otherIndex other oldPriorities |
    otherIndex := self neighborIndexOf: aLabel by: aStep.
    otherIndex ifNil: [ ^ self ].
    fields := self fields.
    desc := self readDescription: aLabel.
    index := fields indexOf: desc.
    other := fields at: otherIndex.
    oldPriorities := fields collect: [ :each | each -> each priority ].
    fields swap: index with: otherIndex.
    self applyOrder: fields.
    self
        record: (self newChange: #move of: desc old: index new: otherIndex
            with: {
                #direction -> (aStep < 0 ifTrue: [ #up ] ifFalse: [ #down ]).
                #neighbor -> other axplId.
                #neighborLabel -> other label })
        undo: [
            oldPriorities do: [ :each | each key priority: each value ].
            self applyOrder: (oldPriorities collect: [ :each | each key ]) ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> applyOrder: someDescriptions [
    "Donne aux champs des priorités croissantes dans cet ordre (sauf pour
    l'annulation, qui a déjà remis les anciennes), puis met le conteneur
    dans cet ordre, qu'il trie par priorité (SRPriorityContainer) ou non."
    | ordered |
    ordered := someDescriptions asArray.
    ((1 to: ordered size - 1) allSatisfy: [ :i | (ordered at: i) priority < (ordered at: i + 1) priority ])
        ifFalse: [ ordered doWithIndex: [ :each :i | each priority: i * 10 ] ].
    metaContainer children removeAll: ordered.
    metaContainer addAll: ordered.
    (metaContainer respondsTo: #resort) ifTrue: [ metaContainer resort ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> traceLog [
    "[t] Date → texte court de chaque événement, dans l'ordre, annulations
    comprises. Calculé à partir des événements : il n'est plus tenu à part.
    Les modifications relues d'un fichier au format 1 n'y figurent pas une
    seconde fois : les lignes de leur ancienne trace y sont déjà."
    ^ ((events reject: [ :each | each at: #fromV1 ifAbsent: [ false ] ])
        collect: [ :each | Association key: (each at: #at ifAbsent: [ nil ]) value: (self titleOf: each) ])
            asOrderedCollection
]

{ #category : 'history' }
AXPLReflexivityEngine >> traceText [
    "[t] La trace complète en phrases, une ligne par événement, avec son auteur."
    ^ String streamContents: [ :s |
        (events reject: [ :each | each at: #fromV1 ifAbsent: [ false ] ]) do: [ :each |
            s nextPutAll: (self titleOf: each); nextPutAll: ' — '; nextPutAll: (self sentenceFor: each).
            (each at: #author ifAbsent: [ nil ]) ifNotNil: [ :who | s nextPutAll: ' (' , who asString , ')' ].
            s cr ] ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> events [
    "💾 Toute l'histoire, annulées et annulations comprises, en données pures."
    ^ (events collect: [ :each | each copy ]) asArray
]

{ #category : 'history' }
AXPLReflexivityEngine >> activeEvents [
    "Les modifications encore en vigueur, de la plus ancienne à la plus récente."
    ^ undoLog collect: [ :each | each first ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> historyOf: anId [
    "④ Les modifications encore actives du champ (par son #axplId), dans
    l'ordre : une modification annulée n'y est plus, un renommage ne fait
    pas perdre la suite."
    | id |
    id := anId ifNotNil: [ anId asSymbol ].
    ^ (self activeEvents select: [ :each | (each at: #id ifAbsent: [ nil ]) = id ]) asArray
]

{ #category : 'history' }
AXPLReflexivityEngine >> lastLabelOfId: anId [
    "Le dernier label connu d'un champ, même retiré du formulaire : celui
    de sa dernière modification, sinon son identifiant."
    | id |
    id := anId asSymbol.
    (self descriptionWithId: id) ifNotNil: [ :desc | ^ desc label ].
    events reverseDo: [ :each |
        (each at: #id ifAbsent: [ nil ]) = id ifTrue: [
            (each at: #op) = #relabel ifTrue: [ ^ each at: #to ].
            (each at: #label ifAbsent: [ nil ]) ifNotNil: [ :label | ^ label ] ] ].
    ^ id asString
]

{ #category : 'history' }
AXPLReflexivityEngine >> historyOfDescription: aDescription [
    ^ self historyOf: aDescription axplId
]

{ #category : 'history' }
AXPLReflexivityEngine >> historySentencesOf: aDescription [
    "⑥ L'histoire du champ en phrases, une par modification encore active."
    ^ (self historyOfDescription: aDescription) collect: [ :each | self sentenceFor: each ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> lastActiveEventOf: aDescription ops: aCollectionOfOps [
    "La plus récente modification encore active de ce champ parmi ces opérations, ou nil."
    ^ (self historyOfDescription: aDescription) reverse
        detect: [ :each | aCollectionOfOps includes: (each at: #op) ]
        ifNone: [ nil ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> hiddenSinceText: aDescription atLevel: aLevel [
    "⑦ Pourquoi la trace dit que ce champ est masqué à ce niveau, ou nil
    s'il est caché depuis sa déclaration. Ex. : « masqué depuis le 14/03/2027
    à 09:05 car son niveau est passé de Simple à Expert »."
    | event |
    event := self lastActiveEventOf: aDescription ops: #( #level #create ).
    event ifNil: [ ^ nil ].
    (event at: #op) = #create ifTrue: [
        ((self levelsBelow: (event at: #level)) includes: aLevel) ifFalse: [ ^ nil ].
        ^ 'masqué depuis sa création pendant l''utilisation ' , (self whenOf: event)
            , ', au niveau ' , (self class levelName: (event at: #level)) ].
    ((self levelsBelow: (event at: #new)) includes: aLevel) ifFalse: [ ^ nil ].
    ^ 'masqué ' , (self sinceOf: event) , ' car son niveau est passé de '
        , (self class levelName: (event at: #old)) , ' à ' , (self class levelName: (event at: #new))
]

{ #category : 'history' }
AXPLReflexivityEngine >> optionalSinceText: aDescription [
    "⑦ Pour un champ masqué parce que facultatif : depuis quand il l'est, ou nil."
    | event |
    event := self lastActiveEventOf: aDescription ops: #( #required ).
    (event isNil or: [ (event at: #new) ]) ifTrue: [ ^ nil ].
    ^ 'facultatif ' , (self sinceOf: event)
]

{ #category : 'templates' }
AXPLReflexivityEngine >> sinceOf: anEvent [
    "« depuis le 14/03/2027 à 09:05 », ou « depuis une date inconnue »."
    ^ (anEvent at: #at ifAbsent: [ nil ])
        ifNil: [ 'depuis une date inconnue' ]
        ifNotNil: [ :at | 'depuis ' , (self class formatDate: at) ]
]

{ #category : 'templates' }
AXPLReflexivityEngine >> whenOf: anEvent [
    ^ self class formatDate: (anEvent at: #at ifAbsent: [ nil ])
]

{ #category : 'templates' }
AXPLReflexivityEngine >> sentenceFor: anEvent [
    "⑤ Un gabarit de phrase par opération, avec la date toujours écrite de
    la même façon (formatDate:). La phrase ne dépend que de l'événement :
    la même trace donne le même texte, avant et après un rechargement."
    | op when |
    op := anEvent at: #op.
    when := self whenOf: anEvent.
    op = #create ifTrue: [ ^ 'créé pendant l''utilisation ' , when ].
    op = #remove ifTrue: [ ^ 'retiré du formulaire ' , when ].
    op = #relabel ifTrue: [
        ^ 'renommé de « ' , (anEvent at: #old) , ' » en « ' , (anEvent at: #new) , ' » ' , when ].
    op = #level ifTrue: [
        ^ 'passé du niveau ' , (self class levelName: (anEvent at: #old))
            , ' au niveau ' , (self class levelName: (anEvent at: #new)) , ' ' , when ].
    op = #required ifTrue: [
        ^ ((anEvent at: #new) ifTrue: [ 'rendu obligatoire ' ] ifFalse: [ 'rendu facultatif ' ]) , when ].
    op = #options ifTrue: [
        ^ 'options changées de « ' , (self optionsText: (anEvent at: #old)) , ' » en « '
            , (self optionsText: (anEvent at: #new)) , ' » ' , when ].
    op = #explain ifTrue: [
        ^ ((anEvent at: #level ifAbsent: [ nil ])
            ifNil: [ 'explication commune changée ' ]
            ifNotNil: [ :level | 'explication du niveau ' , (self class levelName: level) , ' changée ' ]) , when ].
    op = #move ifTrue: [
        ^ ((anEvent at: #direction) = #up
            ifTrue: [ 'monté d''une place, avant « ' ]
            ifFalse: [ 'descendu d''une place, après « ' ])
            , (anEvent at: #neighborLabel) , ' » (place ' , (anEvent at: #old) printString
            , ' → ' , (anEvent at: #new) printString , ') ' , when ].
    op = #hide ifTrue: [ ^ 'masqué à la demande ' , when ].
    op = #show ifTrue: [ ^ 'réaffiché ' , when ].
    op = #undo ifTrue: [
        ^ 'annulation de « ' , (self titleOfSeq: (anEvent at: #undone)) , ' » ' , when ].
    op = #legacy ifTrue: [ ^ (anEvent at: #text) , ' ' , when ].
    ^ op asString , ' ' , when
]

{ #category : 'templates' }
AXPLReflexivityEngine >> optionsText: aCollectionOrNil [
    aCollectionOrNil ifNil: [ ^ '' ].
    ^ ', ' join: (aCollectionOrNil collect: [ :each | each asString ])
]

{ #category : 'templates' }
AXPLReflexivityEngine >> titleOf: anEvent [
    "[t] Le texte court d'un événement, celui de la trace et du menu Annuler."
    | op label |
    op := anEvent at: #op.
    label := anEvent at: #label ifAbsent: [ '' ].
    op = #create ifTrue: [ ^ 'Création : ' , label ].
    op = #remove ifTrue: [ ^ 'Suppression : ' , label ].
    op = #relabel ifTrue: [ ^ 'Renommage : ' , (anEvent at: #from) , ' → ' , (anEvent at: #to) ].
    op = #level ifTrue: [ ^ 'Niveau : ' , label , ' → ' , (anEvent at: #level) asString ].
    op = #required ifTrue: [
        ^ ((anEvent at: #required) ifTrue: [ 'Obligatoire : ' ] ifFalse: [ 'Facultatif : ' ]) , label ].
    op = #options ifTrue: [ ^ 'Options : ' , label , ' → ' , (self optionsText: (anEvent at: #options)) ].
    op = #explain ifTrue: [
        ^ 'Explication : ' , label , ' ['
            , ((anEvent at: #level ifAbsent: [ nil ]) ifNil: [ 'tous niveaux' ] ifNotNil: [ :l | l asString ]) , ']' ].
    op = #move ifTrue: [
        ^ ((anEvent at: #direction) = #up ifTrue: [ 'Monté : ' ] ifFalse: [ 'Descendu : ' ]) , label ].
    op = #hide ifTrue: [ ^ 'Masqué : ' , label ].
    op = #show ifTrue: [ ^ 'Affiché : ' , label ].
    op = #undo ifTrue: [ ^ 'Annulation : ' , (self titleOfSeq: (anEvent at: #undone)) ].
    op = #legacy ifTrue: [ ^ anEvent at: #text ].
    ^ op asString , ' : ' , label
]

{ #category : 'templates' }
AXPLReflexivityEngine >> titleOfSeq: aSeq [
    ^ events
        detect: [ :each | (each at: #seq ifAbsent: [ nil ]) = aSeq ]
        ifFound: [ :each | self titleOf: each ]
        ifNone: [ '?' ]
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> updateExplanation: aLabel forLevel: aLevel with: aText [
    "⑤② Change l'explication d'un champ pour UN niveau (décorateur
    AXPLExplanation, dans les propriétés de la description) ; celles des
    autres niveaux, et l'aide commune, sont conservées. Comme les autres intercessions :
    niveau inconnu refusé, champ inconnu sans effet, changement tracé."
    | desc |
    self assertValidLevel: aLevel.
    desc := self readDescription: aLabel.
    desc ifNil: [ ^ self ].
    self
        changeExplanationOf: desc
        by: [ desc explanation text: aText forLevel: aLevel ]
        as: (self newChange: #explain of: desc
            old: (desc commentFor: aLevel) new: aText
            with: { #level -> aLevel. #text -> aText })
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> updateExplanation: aLabel with: aText [
    "⑤② Donne à un champ la même explication à tous les niveaux."
    | desc |
    desc := self readDescription: aLabel.
    desc ifNil: [ ^ self ].
    self
        changeExplanationOf: desc
        by: [ desc explanation beCommon: aText ]
        as: (self newChange: #explain of: desc
            old: (desc commentFor: (AXPLFormBuilder requiredLevelFor: desc)) new: aText
            with: { #level -> nil. #text -> aText })
]

{ #category : 'private' }
AXPLReflexivityEngine >> changeExplanationOf: aDescription by: aBlock as: aChange [
    "Le décorateur d'explication est modifié EN PLACE : on en garde une
    copie (ou nil s'il n'y en avait pas) pour le remettre tel quel. Le
    #comment de SimpleRene n'est jamais touché."
    | oldExplanation |
    oldExplanation := aDescription axplExplanation copy.
    aBlock value.
    self record: aChange undo: [ aDescription axplExplanation: oldExplanation ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> newChange: anOp of: aDescription old: anOldValue new: aNewValue with: someAssociations [
    "① Une modification en données : l'opération, le champ (son identifiant
    fixe et son label du moment), l'ancienne et la nouvelle valeur, plus ce
    qu'il faut pour la rejouer. record:undo: y ajoute la date et l'auteur."
    | change |
    change := Dictionary new.
    change
        at: #op put: anOp;
        at: #id put: aDescription axplId;
        at: #label put: aDescription label;
        at: #old put: anOldValue;
        at: #new put: aNewValue.
    someAssociations do: [ :each | change at: each key put: each value ].
    ^ change
]

{ #category : 'private' }
AXPLReflexivityEngine >> record: aChange undo: anUndoBlock [
    "[t] + ↶ + 💾 : toute intercession passe par ici. La modification reçoit
    son numéro, sa date et son auteur, entre dans la liste des événements
    (la seule source de la trace) et devient annulable."
    self stamp: aChange.
    events add: aChange.
    undoLog add: { aChange. anUndoBlock }.
    ^ aChange
]

{ #category : 'private' }
AXPLReflexivityEngine >> stamp: anEvent [
    "Au rejeu, l'événement garde le numéro, la date et l'auteur d'origine."
    | seq |
    replaying
        ifNil: [
            anEvent
                at: #at put: self now;
                at: #author put: self author ]
        ifNotNil: [ :saved |
            anEvent
                at: #at put: (saved at: #at ifAbsent: [ nil ]);
                at: #author put: (saved at: #author ifAbsent: [ nil ]).
            (saved at: #fromV1 ifAbsent: [ false ]) ifTrue: [ anEvent at: #fromV1 put: true ] ].
    seq := replaying ifNotNil: [ :saved | saved at: #seq ifAbsent: [ nil ] ].
    (seq isNil or: [ seq <= lastSeq ]) ifTrue: [ seq := lastSeq + 1 ].
    lastSeq := seq.
    anEvent at: #seq put: seq.
    ^ anEvent
]

{ #category : 'accessing' }
AXPLReflexivityEngine >> author [
    "① L'auteur des modifications : celui donné par author:, sinon le nom
    d'auteur de l'image Pharo, sinon « inconnu »."
    author ifNotNil: [ ^ author ].
    ^ [ (Smalltalk at: #Author) uniqueInstance fullNamePrimitive ifEmpty: [ 'inconnu' ] ]
        on: Error
        do: [ 'inconnu' ]
]

{ #category : 'accessing' }
AXPLReflexivityEngine >> author: aString [
    author := aString
]

{ #category : 'accessing' }
AXPLReflexivityEngine >> clock: aBlock [
    "Pour les tests et les démonstrations : un bloc qui rend la date à poser."
    clock := aBlock
]

{ #category : 'accessing' }
AXPLReflexivityEngine >> now [
    ^ clock ifNil: [ DateAndTime now ] ifNotNil: [ clock value ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> canUndo [
    ^ undoLog notEmpty
]

{ #category : 'history' }
AXPLReflexivityEngine >> lastUndoableChange [
    "Texte de l'intercession qu'undoLast annulerait (nil s'il n'y en a pas),
    pour la montrer à l'utilisateur avant de confirmer."
    ^ undoLog ifEmpty: [ nil ] ifNotEmpty: [ self titleOf: undoLog last first ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> undoLast [
    "↶ Défait la dernière intercession encore active et renvoie son texte.
    L'annulation n'est pas elle-même annulable (pas de « rétablir »), mais
    elle entre dans les événements : la trace la montre, l'histoire du
    champ ne montre plus la modification défaite."
    | entry undone |
    undoLog ifEmpty: [ ^ Error signal: 'Aucune modification Ψ à annuler.' ].
    entry := undoLog removeLast.
    undone := entry first.
    entry second value.
    events add: (self stamp: (Dictionary new
        at: #op put: #undo;
        at: #undone put: (undone at: #seq);
        at: #id put: (undone at: #id ifAbsent: [ nil ]);
        at: #label put: (undone at: #label ifAbsent: [ nil ]);
        yourself)).
    ^ self titleOf: undone
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> changes [
    "💾 Les intercessions encore actives (les annulées n'y sont plus), dans
    l'ordre, en données pures."
    ^ (self activeEvents collect: [ :each | each copy ]) asArray
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> replayChanges: aCollection [
    "💾 Rejoue des intercessions sauvegardées par #changes, dans l'ordre,
    par les mêmes méthodes publiques — mêmes vérifications (niveau connu,
    label libre), et elles restent annulables. Chacune garde sa date et son
    auteur d'origine."
    aCollection do: [ :each | self replayChange: each ]
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> restoreEvents: aCollection [
    "💾 Format 2 : remet toute l'histoire. Les modifications encore actives
    sont rejouées (elles retrouvent leur effet et restent annulables) ; les
    annulées, les annulations et les lignes d'une ancienne trace sont
    reprises telles quelles. Les événements reviennent dans le même ordre,
    avec les mêmes numéros, dates et auteurs : la trace et les phrases
    sont identiques à celles d'avant l'enregistrement."
    | saved undone |
    saved := aCollection collect: [ :each | each copy ].
    undone := (saved
        select: [ :each | (each at: #op) = #undo ]
        thenCollect: [ :each | each at: #undone ]) asSet.
    saved do: [ :each |
        (((each at: #op) = #undo or: [ (each at: #op) = #legacy ])
            or: [ undone includes: (each at: #seq ifAbsent: [ nil ]) ])
                ifTrue: [
                    events add: each.
                    lastSeq := lastSeq max: (each at: #seq ifAbsent: [ 0 ]) ]
                ifFalse: [ self replayChange: each ] ]
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> restoreChanges: aCollectionOfChanges legacyTrace: aCollectionOfPairs [
    "💾 Format 1 : la trace n'était que du texte ({horodatage. texte}) et
    les modifications n'avaient ni date ni ancienne valeur. Les lignes de
    trace deviennent des événements #legacy, montrés tels quels ; les
    modifications sont rejouées sur le modèle d'origine, ce qui retrouve
    leurs anciennes valeurs, mais leur date reste inconnue."
    aCollectionOfPairs do: [ :pair |
        lastSeq := lastSeq + 1.
        events add: (Dictionary new
            at: #op put: #legacy;
            at: #seq put: lastSeq;
            at: #at put: pair first;
            at: #text put: pair second;
            yourself) ].
    aCollectionOfChanges do: [ :each |
        | change |
        change := each copy.
        change at: #fromV1 put: true.
        self replayChange: change ]
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> replayChange: aChange [
    "Rejoue une modification sauvegardée. Le champ est retrouvé par son
    identifiant fixe (#id) et non par son label, qui a pu changer depuis ;
    un fichier au format 1, sans #id, est relu par label. Les règles ⑧ ne
    s'appliquent pas au rejeu : un ancien dossier doit rester lisible."
    | op desc |
    op := aChange at: #op.
    op = #create ifTrue: [ ^ self replaying: aChange do: [ self replayCreation: aChange ] ].
    desc := (self descriptionWithId: (aChange at: #id ifAbsent: [ nil ]))
        ifNil: [ self readDescription: (aChange at: #label ifAbsent: [ aChange at: #from ifAbsent: [ nil ] ]) ].
    desc ifNil: [ ^ self ].
    ^ self replaying: aChange do: [ self replay: op of: desc label with: aChange ]
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> replay: op of: aLabel with: aChange [
    op = #remove ifTrue: [ ^ self removeField: aLabel ].
    op = #relabel ifTrue: [ ^ self relabelDescription: aLabel to: (aChange at: #to) ].
    op = #level ifTrue: [ ^ self setLevel: (aChange at: #level) ofDescription: aLabel ].
    op = #required ifTrue: [ ^ self setRequired: (aChange at: #required) ofDescription: aLabel ].
    op = #options ifTrue: [ ^ self setOptions: (aChange at: #options) ofDescription: aLabel ].
    op = #hide ifTrue: [ ^ self hide: aLabel ].
    op = #show ifTrue: [ ^ self show: aLabel ].
    op = #move ifTrue: [
        ^ (aChange at: #direction) = #up
            ifTrue: [ self moveUp: aLabel ]
            ifFalse: [ self moveDown: aLabel ] ].
    op = #explain ifTrue: [
        ^ (aChange at: #level ifAbsent: [ nil ])
            ifNil: [ self updateExplanation: aLabel with: (aChange at: #text) ]
            ifNotNil: [ :lvl | self updateExplanation: aLabel forLevel: lvl with: (aChange at: #text) ] ].
    Error signal: 'Modification Ψ inconnue : ' , op printString
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> replaying: aChange do: aBlock [
    | previous |
    previous := replaying.
    replaying := aChange.
    ^ aBlock ensure: [ replaying := previous ]
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> replayCreation: aChange [
    "Le type vient d'un fichier : on n'instancie qu'une vraie classe de
    description SimpleRene, jamais une classe quelconque nommée dedans."
    | type |
    type := Smalltalk globals at: (aChange at: #type) asSymbol ifAbsent: [ nil ].
    (type isClass and: [ type inheritsFrom: SRDescription ]) ifFalse: [
        Error signal: 'Type de champ inconnu : ' , (aChange at: #type) printString ].
    ^ (aChange at: #options ifAbsent: [ nil ])
        ifNil: [
            self
                createField: (aChange at: #label)
                type: type
                level: (aChange at: #level)
                explanation: (aChange at: #explanation ifAbsent: [ nil ]) ]
        ifNotNil: [ :options |
            self
                createSelectionField: (aChange at: #label)
                options: options
                level: (aChange at: #level)
                explanation: (aChange at: #explanation ifAbsent: [ nil ]) ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> explanationOf: aLabel forLevel: aLevel [
    "② L'explication montrée à ce niveau, ou nil si le champ n'existe pas."
    ^ (self readDescription: aLabel) ifNotNil: [ :desc | desc commentFor: aLevel ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> fields [
    "Les descriptions du formulaire, dans l'ordre d'affichage."
    ^ metaContainer children asArray
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> labels [
    ^ self fields collect: [ :desc | desc label ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> levelOf: aLabel [
    "① Le niveau à partir duquel le champ est visible, ou nil."
    ^ (self readDescription: aLabel) ifNotNil: [ :desc | desc level ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> psiCreatedLabels [
    "Les champs créés à l'exécution par Ψ (et non déclarés dans le code)."
    ^ (self fields select: [ :desc |
        desc axplExplanation notNil and: [ desc axplExplanation isPsiCreated ] ])
            collect: [ :desc | desc label ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> typeOf: aLabel [
    "La classe de description SimpleRene du champ, ou nil."
    ^ (self readDescription: aLabel) ifNotNil: [ :desc | desc class ]
]
