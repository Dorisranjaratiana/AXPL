"
Une fenêtre de saisie d'AXΨL : un message, des lignes « nom : zone de
saisie », un bouton Annuler et un bouton d'action. Elle remplace les
fenêtres de Pharo (UIManager), que Pharo place n'importe où : AXPLFormApp
l'ouvre DANS sa fenêtre (placeDialogWindow:), centrée sous les menus,
jamais plus grande qu'elle.

Exemple :
	dialog := AXPLDialog new
		title: 'Ψ — Nouveau champ';
		addText: 'Nom du champ' key: #label initial: '';
		addChoice: 'Type' key: #type from: #('Texte' 'Nombre') initial: 'Texte';
		require: #label;
		okLabel: 'Créer';
		yourself.
	(app runDialog: dialog) ifTrue: [ dialog valueAt: #label ]
"
Class {
	#name : 'AXPLDialog',
	#superclass : 'SpPresenter',
	#instVars : [
		'title',
		'message',
		'rows',
		'inputs',
		'required',
		'okLabel',
		'cancelLabel',
		'accepted',
		'window',
		'okButton',
		'preferredWidth',
		'longTextHeight',
		'longInputs'
	],
	#category : 'AXPL-UI',
	#package : 'AXPL-UI',
	#tag : 'Dialogs'
}

{ #category : 'initialization' }
AXPLDialog >> initialize [
	super initialize.
	title := 'AXΨL'.
	message := ''.
	rows := OrderedCollection new.
	inputs := Dictionary new.
	longInputs := OrderedCollection new.
	required := OrderedCollection new.
	okLabel := 'OK'.
	cancelLabel := 'Annuler'.
	accepted := false.
	preferredWidth := 440.
	longTextHeight := 220
]

{ #category : 'accessing' }
AXPLDialog >> title [
	^ title
]

{ #category : 'accessing' }
AXPLDialog >> title: aString [
	title := aString
]

{ #category : 'accessing' }
AXPLDialog >> message: aString [
	message := aString asString
]

{ #category : 'accessing' }
AXPLDialog >> text [
	"Le message affiché (texte du guide, d'une explication…)."
	^ message
]

{ #category : 'accessing' }
AXPLDialog >> okLabel [
	^ okLabel
]

{ #category : 'accessing' }
AXPLDialog >> okLabel: aString [
	okLabel := aString
]

{ #category : 'accessing' }
AXPLDialog >> cancelLabel: aStringOrNil [
	"nil : pas de bouton Annuler (simple message à lire)."
	cancelLabel := aStringOrNil
]

{ #category : 'accessing' }
AXPLDialog >> preferredWidth [
	^ preferredWidth
]

{ #category : 'accessing' }
AXPLDialog >> preferredWidth: anInteger [
	preferredWidth := anInteger
]

{ #category : 'accessing' }
AXPLDialog >> longTextHeight: anInteger [
	longTextHeight := anInteger
]

{ #category : 'accessing' }
AXPLDialog >> window [
	^ window
]

{ #category : 'accessing' }
AXPLDialog >> okButton [
	^ okButton
]

{ #category : 'rows' }
AXPLDialog >> addText: aLabel key: aKey initial: aString [
	"Une ligne : un nom et une zone de saisie d'une ligne."
	^ self
		addRow: aLabel
		key: aKey
		input: (self newTextInput
			text: aString asString;
			yourself)
]

{ #category : 'rows' }
AXPLDialog >> addLongText: aLabel key: aKey initial: aString [
	"Une ligne : un nom et une zone de saisie de plusieurs lignes, où le texte
	revient à la ligne pour être vu en entier. La fenêtre est élargie, et la
	zone grandit avec elle."
	| input |
	input := self newText
		beWrapWord;
		text: aString asString;
		yourself.
	longInputs add: input.
	preferredWidth := preferredWidth max: 560.
	^ self addRow: aLabel key: aKey input: input
]

{ #category : 'rows' }
AXPLDialog >> isLongInput: aPresenter [
	^ longInputs includes: aPresenter
]

{ #category : 'rows' }
AXPLDialog >> addChoice: aLabel key: aKey from: aCollection initial: anItem [
	^ self addChoice: aLabel key: aKey from: aCollection initial: anItem display: [ :each | each asString ]
]

{ #category : 'rows' }
AXPLDialog >> addChoice: aLabel key: aKey from: aCollection initial: anItem display: aBlock [
	"Une ligne : un nom et une liste déroulante."
	| list |
	list := self newDropList
		items: aCollection asArray;
		display: aBlock;
		yourself.
	(anItem notNil and: [ aCollection includes: anItem ])
		ifTrue: [ list selectItem: anItem ].
	^ self addRow: aLabel key: aKey input: list
]

{ #category : 'rows' }
AXPLDialog >> addRow: aLabel key: aKey input: aPresenter [
	rows add: (self newLabel label: aLabel; yourself) -> aPresenter.
	inputs at: aKey put: aPresenter.
	^ aPresenter
]

{ #category : 'rows' }
AXPLDialog >> require: aKey [
	"Le bouton d'action reste grisé tant que cette zone est vide."
	required add: aKey
]

{ #category : 'rows' }
AXPLDialog >> presenterAt: aKey [
	^ inputs at: aKey
]

{ #category : 'rows' }
AXPLDialog >> valueAt: aKey [
	"Le texte saisi (sans espaces autour) ou l'élément choisi."
	| input |
	input := inputs at: aKey.
	^ (input respondsTo: #selectedItem)
		ifTrue: [ input selectedItem ]
		ifFalse: [ input text asString trimBoth ]
]

{ #category : 'rows' }
AXPLDialog >> valueAt: aKey put: aString [
	(inputs at: aKey) text: aString asString
]

{ #category : 'actions' }
AXPLDialog >> canAccept [
	^ required allSatisfy: [ :key | (self valueAt: key) notEmpty ]
]

{ #category : 'actions' }
AXPLDialog >> isAccepted [
	^ accepted
]

{ #category : 'actions' }
AXPLDialog >> accept [
	self canAccept ifFalse: [ ^ self ].
	accepted := true.
	window ifNotNil: [ window close ]
]

{ #category : 'actions' }
AXPLDialog >> cancel [
	accepted := false.
	window ifNotNil: [ window close ]
]

{ #category : 'actions' }
AXPLDialog >> updateOkButton [
	okButton ifNotNil: [ okButton enabled: self canAccept ]
]

{ #category : 'layout' }
AXPLDialog >> hasLongMessage [
	"Un message de plusieurs lignes, ou trop long pour une ligne, est
	montré dans une zone de texte qui défile."
	^ (message includes: Character cr) or: [
		(message includes: Character lf) or: [ message size > 60 ] ]
]

{ #category : 'layout' }
AXPLDialog >> messagePresenter [
	self hasLongMessage ifFalse: [
		^ self newLabel label: message; yourself ].
	^ self newText
		text: message;
		beNotEditable;
		yourself
]

{ #category : 'layout' }
AXPLDialog >> buildLayout [
	| box |
	box := SpBoxLayout newTopToBottom
		spacing: 10;
		borderWidth: 12;
		yourself.
	message ifNotEmpty: [
		self hasLongMessage
			ifTrue: [ box add: self messagePresenter ]
			ifFalse: [ box add: self messagePresenter expand: false ] ].
	rows do: [ :row |
		(self isLongInput: row value)
			ifTrue: [
				box add: (SpBoxLayout newLeftToRight
					spacing: 12;
					add: row key width: self labelWidth;
					add: row value;
					yourself) ]
			ifFalse: [
				box
					add: (SpBoxLayout newLeftToRight
						spacing: 12;
						vAlignCenter;
						add: row key width: self labelWidth;
						add: row value;
						yourself)
					withConstraints: [ :c | c height: 28; expand: false ] ] ].
	self layout: box
]

{ #category : 'layout' }
AXPLDialog >> labelWidth [
	"La colonne des noms : assez large pour le plus long."
	^ rows
		inject: 60
		into: [ :max :row | max max: (StandardFonts defaultFont widthOfString: row key label) + 16 ]
]

{ #category : 'layout' }
AXPLDialog >> preferredHeight [
	"Barre de titre et boutons, plus le message et les lignes."
	| height |
	height := 30 + 56 + 24.
	message ifNotEmpty: [
		height := height + (self hasLongMessage ifTrue: [ longTextHeight ] ifFalse: [ 24 ]) + 10 ].
	^ rows inject: height into: [ :total :row |
		total + ((self isLongInput: row value) ifTrue: [ self longInputHeight + 10 ] ifFalse: [ 38 ]) ]
]

{ #category : 'layout' }
AXPLDialog >> longInputHeight [
	"Environ six lignes de texte."
	^ 130
]

{ #category : 'layout' }
AXPLDialog >> preferredExtent [
	^ preferredWidth @ self preferredHeight
]

{ #category : 'opening' }
AXPLDialog >> openIn: anAXPLFormApp blocking: aBoolean [
	"Ouvre la fenêtre de saisie dans celle d'AXΨL. Bloquante : la méthode
	ne revient qu'une fois la fenêtre fermée (isAccepted dit comment)."
	self buildLayout.
	accepted := false.
	window := aBoolean
		ifTrue: [ self asBlockedDialogWindow ]
		ifFalse: [ self asDialogWindow ].
	window
		title: title;
		initialExtent: self preferredExtent.
	cancelLabel ifNotNil: [
		window addButton: cancelLabel do: [ self cancel ] ].
	okButton := window addDefaultButton: okLabel do: [ self accept ].
	required do: [ :key |
		(inputs at: key) whenTextChangedDo: [ self updateOkButton ] ].
	self updateOkButton.
	window whenOpenedDo: [ anAXPLFormApp placeDialogWindow: window ].
	window whenClosedDo: [ anAXPLFormApp dialogWindowClosed: window ].
	window open.
	^ window
]

{ #category : 'initialization' }
AXPLDialog >> initializeDialogWindow: aDialogWindowPresenter [
	"Pas les boutons « Cancel » et « Ok » que Spec ajoute par défaut : les
	nôtres, en français, sont posés par openIn:blocking:."
]
