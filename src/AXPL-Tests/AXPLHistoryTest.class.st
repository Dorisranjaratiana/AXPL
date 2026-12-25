"
Tests of the explanation recalculated from the trace (points 1 to 9):
- each modification carries its date, its author, the old and the new value, and
  the fixed identifier of the field (#axplId);
- the trace and the sentences are calculated from the events, and are identical
  after saving and reloading;
- historyOf: follows a field by its identifier, even renamed;
- one sentence template per operation, with a single date format;
- « Pourquoi ce champ ? » and « Champs masqués » tell the history;
- a required field is never hidden, and each refusal is explained.
The date is fixed (clock:) so that the sentences can be compared.
"
Class {
	#name : 'AXPLHistoryTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'app',
		'engine'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLHistoryTest >> setUp [
	super setUp.
	client := ClientHopital new.
	app := AXPLFormApp new.
	app targetObject: client.
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	engine := app psiEngine.
	engine
		author: 'Doris';
		clock: [ self fixedDate ]
]

{ #category : 'private' }
AXPLHistoryTest >> fixedDate [
	^ DateAndTime year: 2027 month: 3 day: 14 hour: 9 minute: 5 second: 0
]

{ #category : 'private' }
AXPLHistoryTest >> lastSentence [
	^ engine sentenceFor: engine events last
]

{ #category : 'private' }
AXPLHistoryTest >> messagesDuring: aBlock [
	"The messages shown to the user during aBlock; each question receives the answer
	""yes"", without opening a window."
	| messages |
	messages := OrderedCollection new.
	aBlock
		on: ProvideAnswerNotification
		do: [ :n |
			messages add: n messageText.
			n resume: true ].
	^ messages
]

{ #category : 'private' }
AXPLHistoryTest >> reloaded [
	^ AXPLFramework fromStonString: app framework stonString
]

{ #category : 'tests - événements' }
AXPLHistoryTest >> testChaqueModificationPorteSesValeursSaDateEtSonAuteur [
	"① Timestamp, old value, new value and author, for each operation."
	| byOp |
	engine createField: 'Note' type: SRStringDescription level: #expert.
	engine relabelDescription: 'Note' to: 'Note clinique'.
	engine setLevel: #base ofDescription: 'Note clinique'.
	engine setRequired: false ofDescription: 'Nom'.
	engine setOptions: #( 'F' 'M' ) ofDescription: 'Sexe'.
	engine updateExplanation: 'Nom' forLevel: #expert with: 'Nom d''état civil.'.
	engine removeField: 'Note clinique'.
	engine events do: [ :each |
		self assert: (each at: #at) equals: self fixedDate.
		self assert: (each at: #author) equals: 'Doris'.
		self assert: ((each includesKey: #old) and: [ each includesKey: #new ]).
		self assert: (each at: #id) notNil ].
	byOp := [ :op | engine events detect: [ :each | (each at: #op) = op ] ].
	self assert: ((byOp value: #create) at: #new) equals: 'Note'.
	self assert: ((byOp value: #relabel) at: #old) equals: 'Note'.
	self assert: ((byOp value: #relabel) at: #new) equals: 'Note clinique'.
	self assert: ((byOp value: #level) at: #old) equals: #expert.
	self assert: ((byOp value: #level) at: #new) equals: #base.
	self assert: ((byOp value: #required) at: #old) equals: true.
	self assert: ((byOp value: #required) at: #new) equals: false.
	self assert: ((byOp value: #options) at: #old) equals: #( 'Masculin' 'Féminin' 'Autre' ).
	self assert: ((byOp value: #options) at: #new) equals: #( 'F' 'M' ).
	self assert: ((byOp value: #explain) at: #new) equals: 'Nom d''état civil.'.
	self assert: ((byOp value: #remove) at: #old) equals: 'Note clinique'
]

{ #category : 'tests - événements' }
AXPLHistoryTest >> testLesAnciennesValeursSurviventAuRechargement [
	| copie event |
	engine setLevel: #simple ofDescription: 'Allergies'.
	copie := self reloaded psiEngine.
	event := copie events last.
	self assert: (event at: #old) equals: #expert.
	self assert: (event at: #new) equals: #simple.
	self assert: (event at: #author) equals: 'Doris'.
	self assert: (event at: #at) equals: self fixedDate
]

{ #category : 'tests - identifiant' }
AXPLHistoryTest >> testChaqueChampAUnIdentifiantFixe [
	"② Declared: the selector of its accessor; created by Ψ: its #properties key."
	| note |
	self assert: (engine readDescription: 'Nom') axplId equals: #nom.
	self assert: (engine readDescription: 'Allergies') axplId equals: #allergies.
	note := engine createField: 'Note interne' type: SRStringDescription level: #simple.
	self assert: note axplId notNil.
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	self assert: (engine readDescription: 'Nom de naissance') axplId equals: #nom.
	self assert: (engine descriptionWithId: #nom) label equals: 'Nom de naissance'
]

{ #category : 'tests - identifiant' }
AXPLHistoryTest >> testLeRejeuRetrouveLeChampParSonIdentifiant [
	"② The label of a modification may be out of date: the identifier is enough."
	| change |
	change := Dictionary new
		at: #op put: #level;
		at: #id put: #sexe;
		at: #label put: 'Urgent';
		at: #level put: #expert;
		yourself.
	engine replayChanges: { change }.
	self assert: (engine levelOf: 'Sexe') equals: #expert.
	self assert: (engine levelOf: 'Urgent') equals: #simple
]

{ #category : 'tests - identifiant' }
AXPLHistoryTest >> testUnChampPsiGardeSonIdentifiantApresUneAnnulation [
	| c copie |
	engine createField: 'A' type: SRStringDescription level: #simple.
	engine createField: 'B' type: SRStringDescription level: #simple.
	engine undoLast.
	c := engine createField: 'C' type: SRStringDescription level: #simple.
	client properties at: c axplId put: 'valeur de C'.
	copie := self reloaded.
	self assert: (copie psiEngine readDescription: 'C') axplId equals: c axplId.
	self assert: ((copie psiEngine readDescription: 'C') read: copie targetObject) equals: 'valeur de C'.
	self assert: (copie psiEngine historyOf: c axplId) size equals: 1
]

{ #category : 'tests - trace' }
AXPLHistoryTest >> testLaTraceEstCalculeeDesEvenements [
	"③ A single source: the trace is deduced from the events."
	engine relabelDescription: 'Nom' to: 'Identifiant'.
	engine setLevel: #base ofDescription: 'Sexe'.
	engine undoLast.
	self assert: (engine traceLog collect: [ :each | each value ]) asArray
		equals: #( 'Renommage : Nom → Identifiant' 'Niveau : Sexe → base' 'Annulation : Niveau : Sexe → base' ).
	self assert: (engine traceLog collect: [ :each | each key ]) asSet asArray equals: { self fixedDate }.
	self assert: engine events size equals: 3
]

{ #category : 'tests - trace' }
AXPLHistoryTest >> testLaMemeTraceDonneLeMemeTexteApresRechargement [
	"③⑤ Same events, same text: trace, sentences and history."
	| copie |
	engine createField: 'Note' type: SRStringDescription level: #expert.
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	engine setLevel: #expert ofDescription: 'Sexe'.
	engine setOptions: #( 'F' 'M' ) ofDescription: 'Sexe'.
	engine setRequired: false ofDescription: 'Prénom'.
	engine updateExplanation: 'Note' with: 'Aide.'.
	engine undoLast.
	copie := self reloaded psiEngine.
	self assert: copie traceText equals: engine traceText.
	self assert: (copie traceLog collect: [ :each | each key -> each value ]) asArray
		equals: (engine traceLog collect: [ :each | each key -> each value ]) asArray.
	#( #nom #sexe #prenom ) do: [ :id |
		self
			assert: ((copie historyOf: id) collect: [ :each | copie sentenceFor: each ])
			equals: ((engine historyOf: id) collect: [ :each | engine sentenceFor: each ]) ].
	"Reloading twice changes nothing either."
	self assert: (AXPLFramework fromStonString: (AXPLFramework fromStonString: app framework stonString) stonString)
		psiEngine traceText equals: engine traceText
]

{ #category : 'tests - trace' }
AXPLHistoryTest >> testLeFormat2EnregistreLesEvenements [
	| data |
	engine relabelDescription: 'Nom' to: 'Identifiant'.
	data := STON fromString: app framework stonString.
	self assert: (data at: #version) equals: 2.
	self assert: (data at: #events) size equals: 1.
	self deny: (data includesKey: #trace)
]

{ #category : 'tests - trace' }
AXPLHistoryTest >> testUnDossierAuFormat1SeLitToujours [
	"③ The old format: modifications without date or old value, and a text trace.
	The replay recovers the old values; the date remains unknown, and the
	original trace is kept as it is."
	| ancien framework history |
	ancien := Dictionary new
		at: #format put: 'AXPL';
		at: #version put: 1;
		at: #class put: #ClientHopital;
		at: #values put: (Dictionary new at: 'Identifiant' put: 'Rakoto'; yourself);
		at: #psi put: { Dictionary new at: #op put: #relabel; at: #from put: 'Nom'; at: #to put: 'Identifiant'; yourself };
		at: #trace put: { { self fixedDate. 'Rename: Nom → Identifiant' } };
		yourself.
	framework := AXPLFramework fromStonString: (STON toString: ancien).
	self assert: (framework psiEngine readDescription: 'Identifiant') axplId equals: #nom.
	self assert: framework targetObject nom equals: 'Rakoto'.
	self assert: (framework psiEngine traceLog collect: [ :each | each value ]) asArray
		equals: #( 'Rename: Nom → Identifiant' ).
	history := framework psiEngine historyOf: #nom.
	self assert: history size equals: 1.
	self assert: (history first at: #old) equals: 'Nom'.
	self assert: (framework psiEngine sentenceFor: history first)
		equals: 'renommé de « Nom » en « Identifiant » à une date inconnue'.
	"Saved again, it moves to format 2 without losing anything."
	self assert: ((STON fromString: framework stonString) at: #version) equals: 2.
	self assert: (AXPLFramework fromStonString: framework stonString) psiEngine traceText
		equals: framework psiEngine traceText
]

{ #category : 'tests - histoire' }
AXPLHistoryTest >> testLHistoireSuitUnChampRenommeDeuxFois [
	"④"
	| history |
	engine relabelDescription: 'Nom' to: 'Nom de famille'.
	engine updateExplanation: 'Nom de famille' forLevel: #simple with: 'Votre nom.'.
	engine relabelDescription: 'Nom de famille' to: 'Nom de naissance'.
	engine setLevel: #base ofDescription: 'Sexe'.
	history := engine historyOf: #nom.
	self assert: (history collect: [ :each | each at: #op ]) asArray equals: #( #relabel #explain #relabel ).
	self assert: (history collect: [ :each | engine sentenceFor: each ]) asArray equals: #(
		'renommé de « Nom » en « Nom de famille » le 14/03/2027 à 09:05'
		'explication du niveau Simple changée le 14/03/2027 à 09:05'
		'renommé de « Nom de famille » en « Nom de naissance » le 14/03/2027 à 09:05' ).
	self assert: (engine historyOfDescription: (engine readDescription: 'Nom de naissance')) equals: history
]

{ #category : 'tests - histoire' }
AXPLHistoryTest >> testUneModificationAnnuleeDisparaitDeLHistoire [
	"④ It remains in the trace, with its undo."
	engine relabelDescription: 'Nom' to: 'Identifiant'.
	engine setRequired: false ofDescription: 'Identifiant'.
	engine undoLast.
	self assert: ((engine historyOf: #nom) collect: [ :each | each at: #op ]) asArray equals: #( #relabel ).
	engine undoLast.
	self assert: (engine historyOf: #nom) isEmpty.
	self assert: engine traceLog size equals: 4.
	self assert: (self reloaded psiEngine historyOf: #nom) isEmpty
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testGabaritCreation [
	engine createField: 'Note' type: SRStringDescription level: #expert.
	self assert: self lastSentence equals: 'créé pendant l''utilisation le 14/03/2027 à 09:05'
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testGabaritSuppression [
	engine removeField: 'Sexe'.
	self assert: self lastSentence equals: 'retiré du formulaire le 14/03/2027 à 09:05'
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testGabaritRenommage [
	engine relabelDescription: 'Nom' to: 'Nom de naissance'.
	self assert: self lastSentence equals: 'renommé de « Nom » en « Nom de naissance » le 14/03/2027 à 09:05'
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testGabaritNiveau [
	engine setLevel: #expert ofDescription: 'Sexe'.
	self assert: self lastSentence equals: 'passé du niveau Simple au niveau Expert le 14/03/2027 à 09:05'
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testGabaritObligatoireEtFacultatif [
	engine setRequired: true ofDescription: 'Sexe'.
	self assert: self lastSentence equals: 'rendu obligatoire le 14/03/2027 à 09:05'.
	engine setRequired: false ofDescription: 'Nom'.
	self assert: self lastSentence equals: 'rendu facultatif le 14/03/2027 à 09:05'
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testGabaritOptions [
	engine setOptions: #( 'F' 'M' ) ofDescription: 'Sexe'.
	self assert: self lastSentence equals: 'options changées de « Masculin, Féminin, Autre » en « F, M » le 14/03/2027 à 09:05'
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testGabaritExplication [
	engine updateExplanation: 'Nom' forLevel: #expert with: 'Nom d''état civil.'.
	self assert: self lastSentence equals: 'explication du niveau Expert changée le 14/03/2027 à 09:05'.
	engine updateExplanation: 'Nom' with: 'Votre nom.'.
	self assert: self lastSentence equals: 'explication commune changée le 14/03/2027 à 09:05'
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testGabaritAnnulation [
	engine relabelDescription: 'Nom' to: 'Identifiant'.
	engine undoLast.
	self assert: self lastSentence equals: 'annulation de « Renommage : Nom → Identifiant » le 14/03/2027 à 09:05'
]

{ #category : 'tests - gabarits' }
AXPLHistoryTest >> testLesDatesSEcriventToujoursDeLaMemeFacon [
	"⑤ Day and month on two digits, hour and minutes too."
	self
		assert: (AXPLReflexivityEngine formatDate: (DateAndTime year: 2027 month: 1 day: 4 hour: 8 minute: 3 second: 59))
		equals: 'le 04/01/2027 à 08:03'.
	self
		assert: (AXPLReflexivityEngine formatDate: (DateAndTime year: 2027 month: 12 day: 31 hour: 23 minute: 30 second: 0))
		equals: 'le 31/12/2027 à 23:30'.
	self assert: (AXPLReflexivityEngine formatDate: nil) equals: 'à une date inconnue'
]

{ #category : 'tests - explications' }
AXPLHistoryTest >> testPourquoiCeChampRaconteSonHistoire [
	"⑥ The history comes after the current state of the field."
	| text |
	engine relabelDescription: 'Sexe' to: 'Genre'.
	engine setRequired: true ofDescription: 'Genre'.
	app updateInterface.
	app levelDropList selectItem: #simple.
	text := (app rootCommandsGroup / 'Menu' / 'Champs' / 'Genre' / 'Pourquoi ce champ ?') innerCommand explanationText.
	self assert: (text includesSubstring: 'champ obligatoire').
	self assert: (text includesSubstring: 'Histoire du champ :').
	self assert: (text includesSubstring: '- Renommé de « Sexe » en « Genre » le 14/03/2027 à 09:05').
	self assert: (text includesSubstring: '- Rendu obligatoire le 14/03/2027 à 09:05').
	self assert: (text indexOfSubCollection: 'champ obligatoire') < (text indexOfSubCollection: 'Histoire du champ').
	"A field never modified has no history to tell."
	text := (app rootCommandsGroup / 'Menu' / 'Champs' / 'Prénom' / 'Pourquoi ce champ ?') innerCommand explanationText.
	self deny: (text includesSubstring: 'Histoire du champ')
]

{ #category : 'tests - explications' }
AXPLHistoryTest >> testLesChampsMasquesSontExpliquesParLaTrace [
	"⑦"
	| text |
	engine setLevel: #expert ofDescription: 'Sexe'.
	engine createField: 'Note' type: SRStringDescription level: #base.
	app levelDropList selectItem: #simple.
	text := app hiddenFieldsExplanationText: (app framework hiddenFieldsIn: app currentContext).
	self assert: (text includesSubstring: 'Sexe - visible à partir du niveau Expert (masqué depuis le 14/03/2027 à 09:05 car son niveau est passé de Simple à Expert)').
	self assert: (text includesSubstring: 'Note - visible à partir du niveau Base (masqué depuis sa création pendant l''utilisation le 14/03/2027 à 09:05, au niveau Base)').
	"A field hidden since its declaration has no history."
	self assert: (text includesSubstring: 'Allergies - visible à partir du niveau Expert :').
	"Optional and hidden by « obligatoires seulement »: since when."
	engine setRequired: false ofDescription: 'Prénom'.
	self
		assert: (app
			hidingStoryOf: (engine readDescription: 'Prénom')
			in: (AXPLContext level: #simple) & AXPLContext requiredOnly)
		equals: 'facultatif depuis le 14/03/2027 à 09:05'
]

{ #category : 'tests - refus' }
AXPLHistoryTest >> testOnNeCachePasUnChampObligatoire [
	"⑧ The refusal says why and what to do; nothing is modified or traced."
	| refus |
	refus := [ engine setLevel: #expert ofDescription: 'Nom'. nil ]
		on: AXPLRefusal
		do: [ :err | err messageText ].
	self assert: refus equals: 'Impossible de passer « Nom » au niveau Expert : ce champ est obligatoire, et les niveaux Simple et Base ne le verraient plus, donc ne pourraient plus enregistrer. Rendez-le d''abord facultatif.'.
	self assert: (engine levelOf: 'Nom') equals: #simple.
	self assert: engine events isEmpty.
	refus := [ engine setLevel: #base ofDescription: 'Nom'. nil ]
		on: AXPLRefusal
		do: [ :err | err messageText ].
	self assert: (refus includesSubstring: 'le niveau Simple ne le verrait plus, donc ne pourrait plus enregistrer').
	"Optional first: the level change is then allowed."
	engine setRequired: false ofDescription: 'Nom'.
	engine setLevel: #expert ofDescription: 'Nom'.
	self assert: (engine levelOf: 'Nom') equals: #expert
]

{ #category : 'tests - refus' }
AXPLHistoryTest >> testOnNeRendPasObligatoireUnChampQueLeNiveauLePlusBasNeVoitPas [
	"⑧"
	| refus |
	refus := [ engine setRequired: true ofDescription: 'Allergies'. nil ]
		on: AXPLRefusal
		do: [ :err | err messageText ].
	self assert: refus equals: 'Impossible de rendre « Allergies » obligatoire : il n''est visible qu''à partir du niveau Expert, et les niveaux Simple et Base ne pourraient plus enregistrer sans le voir. Passez-le d''abord au niveau Simple.'.
	self deny: (engine readDescription: 'Allergies') isRequired.
	self assert: engine events isEmpty
]

{ #category : 'tests - refus' }
AXPLHistoryTest >> testLesRefusSontExpliquesALUtilisateur [
	"⑧ Through the Ψ menus, the refusal is displayed with its reason."
	| messages |
	messages := self messagesDuring: [ app runPsiToggleRequired: 'Allergies' ].
	self assert: (messages last includesSubstring: 'Impossible de rendre « Allergies » obligatoire').
	self assert: messages size equals: 2.
	self deny: (engine readDescription: 'Allergies') isRequired.
	self deny: engine canUndo
]

{ #category : 'tests - refus' }
AXPLHistoryTest >> testUnAncienDossierSeRelitMalgreLaRegle [
	"⑧ A record saved before the rule is not refused on replay."
	| change |
	change := Dictionary new
		at: #op put: #required;
		at: #id put: #allergies;
		at: #label put: 'Allergies';
		at: #required put: true;
		yourself.
	engine replayChanges: { change }.
	self assert: (engine readDescription: 'Allergies') isRequired
]

{ #category : 'tests - refus' }
AXPLHistoryTest >> testCanSaveSignaleUnChampInvalideMasque [
	"⑧ Old record: Statut de Sortie required but hidden at Simple level."
	| messages |
	engine replayChanges: { Dictionary new
		at: #op put: #required;
		at: #id put: (engine readDescription: 'Statut de Sortie') axplId;
		at: #label put: 'Statut de Sortie';
		at: #required put: true;
		yourself }.
	client nom: 'Rakoto'; prenom: 'Jean'; age: 40.
	app levelDropList selectItem: #simple.
	messages := self messagesDuring: [ self deny: app canSave ].
	self assert: (messages last includesSubstring: '- Statut de Sortie - masqué dans « Niveau Simple » (visible à partir du niveau Expert) : affichez-le pour le remplir').
	"At Expert level, it is visible: nothing more to say than its name."
	app levelDropList selectItem: #expert.
	messages := self messagesDuring: [ self deny: app canSave ].
	self assert: (messages last includesSubstring: '- Statut de Sortie').
	self deny: (messages last includesSubstring: 'masqué')
]
