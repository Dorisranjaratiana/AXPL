"
AXPL's Ψ reflexivity engine: the form can observe itself and modify itself
while the application is running, without recompiling or restarting. It acts
on the metaContainer (the SimpleRene descriptions of the form), never on the
code of the business class. One instance per form, created by AXPLFramework
(framework psiEngine).

API, in three families (method categories of the same name):

INTROSPECTION ③: reading the meta-model
  fields, labels                       the fields of the form
  readDescription: aLabel              the SimpleRene description of a field (or nil)
  descriptionWithId: anId              the same, by its fixed identifier #axplId
  levelOf: / typeOf: aLabel            its level, its description class
  explanationOf: aLabel forLevel: aLvl its explanation ② at this level
  psiCreatedLabels                     the fields created at run time by Ψ

INTERCESSION ④⑤⑥⑨: modifying the meta-model at run time
  createField:type:level:explanation:                  ⑥ new field (Text, Number, Boolean, Date…)
  createSelectionField:options:level:explanation:      ⑥ new choice field
  removeField:                                         ⑥ remove a field
  relabelDescription:to:                               ④ rename (explanations are kept)
  setLevel:ofDescription:                              ⑨ change the level that sees the field
  setRequired:ofDescription:                           make a field required or optional
  setOptions:ofDescription:                            change the options of a choice field
  moveUp: / moveDown: aLabel                           ⑬ reorder: move up or down one place
  hide: / show: aLabel                                 ⑭ hide an optional field, then show it again
  updateExplanation:forLevel:with: / updateExplanation:with:   ⑤② change the explanation
  markReviewed: aLabel                                 ② the text was read again and is still right
Guarantees: an unknown level is refused, a duplicate label is refused, an
unknown field has no effect; a required field is never hidden from the lower
levels (AXPLRefusal, with the reason); a created field has no instance
variable, its value lives in the object's #properties dictionary
(SRPluggableAccessor).

HISTORY [t] ↶ 💾: keeping the trace, undoing, replaying
A single source: the list of events (events). Each modification there is a
Dictionary of plain data: #op, #seq (its number), #id (the field, by its
#axplId), #label, #old and #new (old and new value), #at (DateAndTime) and
#author. An undo is an #undo event pointing to the #seq it reverts.
Everything else is calculated from it:
  traceLog                             date → short text of each event
  sentenceFor: anEvent                 the sentence of an event (« renommé de X en Y le … »)
  unreviewedChangesOf: aDesc forLevel:  the changes made after the text of a level was written
  unreviewedLevelsOf: aDesc             the levels whose text has such changes
  historyOf: anId                      the modifications of a field still in force, in order
  canUndo, lastUndoableChange, undoLast   undo, from the most recent to the oldest
  changes, replayChanges:              the modifications in force, to replay them
  events, restoreEvents:               the whole history, for saving (format 2)
  restoreChanges:legacyTrace:          reads back a format 1 save

Full scenario: AXPLReflexiveScenario (package AXPL-Scenarios).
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
	"⑤ The only way to write a date in the sentences: « le 14/03/2027 à 09:05 ».
	A modification read back from a format 1 save has no date: we say so
	rather than invent one."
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
	"Simple, Base, Expert… as the user reads it."
	^ aLevel ifNil: [ '?' ] ifNotNil: [ aLevel asString capitalized ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> accessorFor: aKey [
    "Reads/writes in the #properties dictionary of the target object rather than
    in a fixed instance variable: this is what lets Ψ create a field that the
    business class never declared."
    ^ SRPluggableAccessor
        read: [ :model | model properties at: aKey ifAbsent: [ nil ] ]
        write: [ :model :value | model properties at: aKey put: value ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> accessorKeyFor: aLabel [
    "Derives a stable key for #properties from a free label. The counter
    guarantees uniqueness even if two fields created in the same session share
    the same label. On replay, the original key, kept in the event (#id), is
    reused as is."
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
    "A replayed key (note3): the next fields created will go beyond it."
    | key index |
    key := aKey asString.
    index := key size.
    [ index > 0 and: [ (key at: index) isDigit ] ] whileTrue: [ index := index - 1 ].
    index < key size ifTrue: [
        nextKeyId := nextKeyId max: (key copyFrom: index + 1 to: key size) asNumber ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> assertLabelAvailable: aLabel [
    "readDescription: does a detect: that only returns the FIRST field found; a
    duplicate label would make the second field unreachable for
    relabelDescription:/removeField:. We refuse the creation rather than let
    this silent trap happen."
    (self readDescription: aLabel) ifNotNil: [
        Error signal: 'Un champ "' , aLabel , '" existe déjà.' ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> assertValidLevel: aLevel [
    "An unknown level (#inconnu, a typo, a string received from the web...) would
    make the field invisible at every level except #expert, with no error: we
    refuse rather than hide it silently."
    (AXPLFormBuilder levels includes: aLevel) ifFalse: [
        Error signal: 'Niveau invalide : ' , aLevel printString ,
            ' (attendu l''un de ' , AXPLFormBuilder levels printString , ')' ]
]

{ #category : 'rules' }
AXPLReflexivityEngine >> levelsBelow: aLevel [
    "The levels that do not see a field placed at aLevel."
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
    "⑧ The reason why this level change is refused, or nil. A required field
    hidden at a level would prevent that level from saving: it must stay
    visible at the lowest level."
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
    "⑧ The reason why this field cannot be made required, or nil: a level that
    does not see it could no longer save."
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
    "⑥ Creates a new field (String/Number/Boolean/Date) at run time."
    ^ self createField: aLabel type: aDescriptionClass level: aLevel explanation: nil
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> createField: aLabel type: aDescriptionClass level: aLevel explanation: aTextOrNil [
    "⑥② Creates a new field (String/Number/Boolean/Date) at run time, with its
    explanation from the start: a field created by Ψ must not be the only one
    of the form left without help for the user."
    | desc |
    self assertValidLevel: aLevel.
    self assertLabelAvailable: aLabel.
    desc := aDescriptionClass new.
    ^ self register: desc labelled: aLabel level: aLevel explanation: aTextOrNil
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> createSelectionField: aLabel options: aCollection level: aLevel [
    "⑥ Creates a new choice field (SRSingleOptionDescription) at run time."
    ^ self createSelectionField: aLabel options: aCollection level: aLevel explanation: nil
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> createSelectionField: aLabel options: aCollection level: aLevel explanation: aTextOrNil [
    "⑥② Creates a new choice field (SRSingleOptionDescription) at run time, with
    its explanation."
    | desc |
    self assertValidLevel: aLevel.
    self assertLabelAvailable: aLabel.
    desc := SRSingleOptionDescription new options: aCollection; yourself.
    ^ self register: desc labelled: aLabel level: aLevel explanation: aTextOrNil
]

{ #category : 'private' }
AXPLReflexivityEngine >> register: aDescription labelled: aLabel level: aLevel explanation: aTextOrNil [
    "Common part of the creations ⑥: accessor to #properties, fixed identifier
    (the same key), level, position at the end of the form, optional
    explanation ②, trace [t]."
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
    "Places a new field after all the existing fields."
    ^ (metaContainer children
        ifEmpty: [ 0 ]
        ifNotEmpty: [ :children | (children collect: [ :d | d priority ]) max ]) + 10
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> removeField: aLabel [
    "⑥ Removes a whole field from the metaContainer at run time."
    | desc |
    desc := self readDescription: aLabel.
    desc ifNotNil: [
        metaContainer remove: desc.
        "Put back into the container sorted by priority, the field gets back its
        place, its accessor (hence its value) and its explanations."
        self
            record: (self newChange: #remove of: desc old: aLabel new: nil with: #())
            undo: [ metaContainer add: desc ] ].
]

{ #category : 'accessing' }
AXPLReflexivityEngine >> metaContainer: aContainer [
    "Each field receives its fixed identifier #axplId, if it does not have one yet."
    metaContainer := aContainer.
    metaContainer children do: [ :desc |
        desc axplId ifNil: [ desc axplId: (self declaredIdOf: desc) ] ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> declaredIdOf: aDescription [
    "② The identifier of a field declared in descriptionForAXPL: the selector of
    its accessor (#nom, #allergies…), which does not change when Ψ renames the
    field. Failing that, its label at declaration time."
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
    "② The field by its fixed identifier, whatever its current label."
    anId ifNil: [ ^ nil ].
    ^ metaContainer children
        detect: [ :d | d axplId = anId asSymbol ]
        ifNone: [ nil ]
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> relabelDescription: oldLabel to: newLabel [
    "④ Touches ONLY the label: the explanations graded by level (②) still describe
    the same field and must survive the renaming. The identifier #axplId does
    not change: the history follows the field."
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
    "⑨ Changes the level that sees the field. ⑧ Refused (AXPLRefusal, with the
    reason) if it would hide a required field from the lower levels."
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
    "Makes a field required (true) or optional (false): SimpleRene's beRequired
    rule, read by validation and by the AXPLRequiredOnlyContext context.
    Unknown field or already in this state: no effect; otherwise traced,
    undoable and replayed from a save.
    ⑧ Refused (AXPLRefusal) for a field that the lowest level does not see."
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
    "Replaces the options of a choice field (SimpleRene's SROptionDescription).
    Refused for another type of field or an empty list; unknown field has no
    effect; traced, undoable and replayed."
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
    "⑬ Moves the field up one place in the form (before its neighbour above).
    Already first, or unknown field: no effect."
    ^ self move: aLabel by: -1
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> moveDown: aLabel [
    "⑬ Moves the field down one place (after its neighbour below)."
    ^ self move: aLabel by: 1
]

{ #category : 'testing' }
AXPLReflexivityEngine >> canMove: aLabel by: aStep [
    "The field exists and has a neighbour in this direction."
    ^ (self neighborIndexOf: aLabel by: aStep) notNil
]

{ #category : 'private' }
AXPLReflexivityEngine >> neighborIndexOf: aLabel by: aStep [
    "The position of the first field not hidden in this direction, or nil: hidden
    fields are stepped over, so that the move is visible."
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
    "⑭ Hides a field at every level, without removing it: its value and history
    remain. Unknown or already hidden field: no effect.
    ⑧ Refused (AXPLRefusal) for a required field."
    | desc |
    desc := self readDescription: aLabel.
    (desc isNil or: [ desc isHiddenByPsi ]) ifTrue: [ ^ self ].
    (desc isRequired and: [ replaying isNil ]) ifTrue: [
        ^ AXPLRefusal signal: (self refusalToHide: desc) ].
    self setHidden: true of: desc as: #hide
]

{ #category : 'intercession' }
AXPLReflexivityEngine >> show: aLabel [
    "⑭ Shows a hidden field again. Unknown or visible field: no effect."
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
    "The fields hidden on request, in form order."
    ^ (self fields select: [ :each | each isHiddenByPsi ]) collect: [ :each | each label ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> hiddenByPsiSinceText: aDescription [
    "⑭ For a field hidden on request: since when and by whom, or nil."
    | event |
    event := self lastActiveEventOf: aDescription ops: #( #hide ).
    event ifNil: [ ^ nil ].
    ^ (self sinceOf: event) , ' par ' , (event at: #author ifAbsent: [ 'inconnu' ])
]

{ #category : 'private' }
AXPLReflexivityEngine >> move: aLabel by: aStep [
    "Swaps the field with its neighbour. The display order is the priority of the
    descriptions (SimpleRene): the fields are first renumbered in steps of 10
    in the displayed order (a field created by Ψ may share its priority with
    another), then the two are swapped. Traced, undoable and replayed like the
    other intercessions; the event keeps the old and new positions, and the
    neighbour."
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
    "Gives the fields increasing priorities in this order (except for undo, which
    has already restored the old ones), then puts the container in this order,
    whether it sorts by priority (SRPriorityContainer) or not."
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
    "[t] Date → short text of each event, in order, undos included. Calculated
    from the events: it is no longer kept separately. Modifications read back
    from a format 1 file do not appear a second time: the lines of their old
    trace are already there."
    ^ ((events reject: [ :each | each at: #fromV1 ifAbsent: [ false ] ])
        collect: [ :each | Association key: (each at: #at ifAbsent: [ nil ]) value: (self titleOf: each) ])
            asOrderedCollection
]

{ #category : 'history' }
AXPLReflexivityEngine >> traceText [
    "[t] The complete trace in sentences, one line per event, with its author."
    ^ String streamContents: [ :s |
        (events reject: [ :each | each at: #fromV1 ifAbsent: [ false ] ]) do: [ :each |
            s nextPutAll: (self titleOf: each); nextPutAll: ' - '; nextPutAll: (self sentenceFor: each).
            (each at: #author ifAbsent: [ nil ]) ifNotNil: [ :who | s nextPutAll: ' (' , who asString , ')' ].
            s cr ] ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> events [
    "💾 The whole history, undone events and undos included, as plain data."
    ^ (events collect: [ :each | each copy ]) asArray
]

{ #category : 'history' }
AXPLReflexivityEngine >> activeEvents [
    "The modifications still in force, from the oldest to the most recent."
    ^ undoLog collect: [ :each | each first ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> historyOf: anId [
    "④ The modifications of the field (by its #axplId) still in force, in order:
    an undone modification is no longer there, a renaming does not lose what
    follows."
    | id |
    id := anId ifNotNil: [ anId asSymbol ].
    ^ (self activeEvents select: [ :each | (each at: #id ifAbsent: [ nil ]) = id ]) asArray
]

{ #category : 'history' }
AXPLReflexivityEngine >> unreviewedChangesOf: aDescription forLevel: aLevel [
    "② The modifications still in force that are more recent than the text shown
    at aLevel: the text was written before them, so it may no longer be true.
    Empty if there is no text, or if the level does not see the field."
    ^ self
        changesAfterTextOf: aDescription
        forLevel: aLevel
        in: (self historyOfDescription: aDescription)
]

{ #category : 'history' }
AXPLReflexivityEngine >> unreviewedLevelsOf: aDescription [
    "② The levels whose text is older than a modification of the field."
    | history |
    history := self historyOfDescription: aDescription.
    ^ (AXPLFormBuilder levels select: [ :level |
        (self changesAfterTextOf: aDescription forLevel: level in: history) isNotEmpty ]) asArray
]

{ #category : 'private' }
AXPLReflexivityEngine >> changesAfterTextOf: aDescription forLevel: aLevel in: aHistory [
    "Events are ordered by their number (#seq), not by their date: two dates can
    be equal, or unknown. A text declared in descriptionForAXPL was written
    before every event."
    | levels written |
    levels := AXPLFormBuilder levels.
    (levels indexOf: aLevel) < (levels indexOf: (AXPLFormBuilder requiredLevelFor: aDescription))
        ifTrue: [ ^ #() ].
    (aDescription commentFor: aLevel) isEmpty ifTrue: [ ^ #() ].
    written := aHistory inject: 0 into: [ :last :each |
        (self event: each coversTextOf: aLevel)
            ifTrue: [ last max: (each at: #seq) ]
            ifFalse: [ last ] ].
    ^ aHistory select: [ :each |
        (each at: #seq) > written
            and: [ #( #relabel #options #required #level ) includes: (each at: #op) ] ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> event: anEvent coversTextOf: aLevel [
    "Does this event write, or confirm, the text shown at aLevel?"
    (anEvent at: #op) = #explain ifTrue: [
        | level |
        level := anEvent at: #level ifAbsent: [ nil ].
        ^ level isNil or: [ level = aLevel ] ].
    ^ (anEvent at: #op) = #review and: [ (anEvent at: #levels) includes: aLevel ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> lastLabelOfId: anId [
    "The last known label of a field, even one removed from the form: that of its
    last modification, otherwise its identifier."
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
    "⑥ The history of the field in sentences, one per modification still in force."
    ^ (self historyOfDescription: aDescription) collect: [ :each | self sentenceFor: each ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> lastActiveEventOf: aDescription ops: aCollectionOfOps [
    "The most recent modification of this field still in force among these operations, or nil."
    ^ (self historyOfDescription: aDescription) reverse
        detect: [ :each | aCollectionOfOps includes: (each at: #op) ]
        ifNone: [ nil ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> hiddenSinceText: aDescription atLevel: aLevel [
    "⑦ Why the trace says this field is hidden at this level, or nil if it has
    been hidden since its declaration. E.g. « masqué depuis le 14/03/2027 à
    09:05 car son niveau est passé de Simple à Expert »."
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
    "⑦ For a field hidden because it is optional: since when it has been, or nil."
    | event |
    event := self lastActiveEventOf: aDescription ops: #( #required ).
    (event isNil or: [ (event at: #new) ]) ifTrue: [ ^ nil ].
    ^ 'facultatif ' , (self sinceOf: event)
]

{ #category : 'templates' }
AXPLReflexivityEngine >> sinceOf: anEvent [
    "« depuis le 14/03/2027 à 09:05 », or « depuis une date inconnue »."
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
    "⑤ One sentence template per operation, with the date always written the same
    way (formatDate:). The sentence depends only on the event: the same trace
    gives the same text, before and after a reload."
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
    op = #review ifTrue: [
        ^ ((anEvent at: #levels) size = 1
            ifTrue: [ 'explication du niveau ' ]
            ifFalse: [ 'explication des niveaux ' ])
            , (self namesOfLevels: (anEvent at: #levels)) , ' relue ' , when ].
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
    "[t] The short text of an event, as shown in the trace and the Undo menu."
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
    op = #review ifTrue: [ ^ 'Explication relue : ' , label ].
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
    "⑤② Changes the explanation of a field for ONE level (AXPLExplanation
    decorator, in the description's properties); those of the other levels,
    and the common help, are kept. Like the other intercessions: unknown level
    refused, unknown field has no effect, change traced."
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
    "⑤② Gives a field the same explanation at every level."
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

{ #category : 'intercession' }
AXPLReflexivityEngine >> markReviewed: aLabel [
    "② The explanation of the field was read again and is still right: records it,
    so that the warning goes away. It covers the levels whose text is flagged and
    those showing the same text. Nothing to review, or unknown field: no effect."
    | desc texts |
    desc := self readDescription: aLabel.
    desc ifNil: [ ^ self ].
    texts := (self unreviewedLevelsOf: desc) collect: [ :level | desc commentFor: level ].
    texts ifEmpty: [ ^ self ].
    self
        recordReviewOf: desc
        levels: (AXPLFormBuilder levels select: [ :level | texts includes: (desc commentFor: level) ]) asArray
]

{ #category : 'private' }
AXPLReflexivityEngine >> recordReviewOf: aDescription levels: aCollection [
    "Changes nothing in the form: the event alone says the text was reviewed, and
    undoing it removes it from the history."
    self
        record: (self newChange: #review of: aDescription
            old: nil new: nil
            with: { #levels -> aCollection })
        undo: [ ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> changeExplanationOf: aDescription by: aBlock as: aChange [
    "The explanation decorator is modified IN PLACE: a copy is kept (or nil if
    there was none) to put it back as it was. SimpleRene's #comment is never
    touched."
    | oldExplanation |
    oldExplanation := aDescription axplExplanation copy.
    aBlock value.
    self record: aChange undo: [ aDescription axplExplanation: oldExplanation ]
]

{ #category : 'private' }
AXPLReflexivityEngine >> newChange: anOp of: aDescription old: anOldValue new: aNewValue with: someAssociations [
    "① A modification as data: the operation, the field (its fixed identifier and
    its label at that moment), the old and new value, plus what is needed to
    replay it. record:undo: adds the date and the author."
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
    "[t] + ↶ + 💾: every intercession goes through here. The modification receives
    its number, date and author, enters the list of events (the only source of
    the trace) and becomes undoable."
    self stamp: aChange.
    events add: aChange.
    undoLog add: { aChange. anUndoBlock }.
    ^ aChange
]

{ #category : 'private' }
AXPLReflexivityEngine >> stamp: anEvent [
    "On replay, the event keeps its original number, date and author."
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
    "① The author of the modifications: the one given by author:, otherwise the
    Pharo image's author name, otherwise « inconnu »."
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
    "For tests and demonstrations: a block answering the date to record."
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
    "Text of the intercession that undoLast would undo (nil if there is none), to
    show it to the user before confirming."
    ^ undoLog ifEmpty: [ nil ] ifNotEmpty: [ self titleOf: undoLog last first ]
]

{ #category : 'history' }
AXPLReflexivityEngine >> undoLast [
    "↶ Undoes the last intercession still in force and returns its text. The undo
    cannot itself be undone (no ""redo""), but it enters the events: the trace
    shows it, the field's history no longer shows the undone modification."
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
    "💾 The intercessions still in force (undone ones are no longer there), in
    order, as plain data."
    ^ (self activeEvents collect: [ :each | each copy ]) asArray
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> replayChanges: aCollection [
    "💾 Replays intercessions saved by #changes, in order, through the same public
    methods: same checks (known level, free label), and they remain undoable.
    Each keeps its original date and author."
    aCollection do: [ :each | self replayChange: each ]
]

{ #category : 'persistence' }
AXPLReflexivityEngine >> restoreEvents: aCollection [
    "💾 Format 2: restores the whole history. The modifications still in force are
    replayed (they take effect again and remain undoable); the undone ones,
    the undos and the lines of an old trace are taken over as they are. The
    events come back in the same order, with the same numbers, dates and
    authors: the trace and the sentences are identical to those before saving."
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
    "💾 Format 1: the trace was only text ({timestamp. text}) and the
    modifications had neither date nor old value. The trace lines become
    #legacy events, shown as they are; the modifications are replayed on the
    original model, which recovers their old values, but their date remains
    unknown."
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
    "Replays a saved modification. The field is found by its fixed identifier
    (#id) and not by its label, which may have changed since; a format 1 file,
    without #id, is read by label. The ⑧ rules do not apply on replay: an old
    record must remain readable."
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
    op = #review ifTrue: [
        ^ self recordReviewOf: (self readDescription: aLabel) levels: (aChange at: #levels) ].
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
    "The type comes from a file: only a real SimpleRene description class is
    instantiated, never an arbitrary class named in it."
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
    "② The explanation shown at this level, or nil if the field does not exist."
    ^ (self readDescription: aLabel) ifNotNil: [ :desc | desc commentFor: aLevel ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> fields [
    "The descriptions of the form, in display order."
    ^ metaContainer children asArray
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> labels [
    ^ self fields collect: [ :desc | desc label ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> levelOf: aLabel [
    "① The level from which the field is visible, or nil."
    ^ (self readDescription: aLabel) ifNotNil: [ :desc | desc level ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> psiCreatedLabels [
    "The fields created at run time by Ψ (and not declared in the code)."
    ^ (self fields select: [ :desc |
        desc axplExplanation notNil and: [ desc axplExplanation isPsiCreated ] ])
            collect: [ :desc | desc label ]
]

{ #category : 'introspection' }
AXPLReflexivityEngine >> typeOf: aLabel [
    "The SimpleRene description class of the field, or nil."
    ^ (self readDescription: aLabel) ifNotNil: [ :desc | desc class ]
]
