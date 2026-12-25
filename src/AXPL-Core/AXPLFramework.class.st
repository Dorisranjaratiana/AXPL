"
""Entry facade of the AXPL framework. It hides the manual assembly of ① and Ψ
that a user of the framework used to redo by hand at every integration point
(AXPLFormApp, the tests...):
deriving the metaContainer from targetObject class descriptionForAXPL,
building an AXPLFormBuilder to filter by level, and creating ONE instance of
AXPLReflexivityEngine per target, never recreated between redraws, as the
class comment of AXPLReflexivityEngine asks (until then only a wish: nothing
really enforced it).

It does NOT build the visitor in place of the caller: all visitors are
created by AXPLVisitor class >> on:level:, but each target may also ask for
what it needs itself (AXPLSpecVisitor: a Spec2 presenter for its widget
factories). The facade therefore stops at visibleFieldsAt:, which returns a
Collection of descriptions ready to be passed to visit: on any concrete
AXPLVisitor.

💾 STON saving (saveTo: / loadFrom:, stonString / fromStonString:):
a record = the class of the object, its values read THROUGH THE DESCRIPTIONS
(label → value; passwords are never written in clear), and the whole history
of Ψ modifications (psiEngine events: each modification with its date, its
author, the old and the new value, and the undos). The trace is not written
separately: it is recalculated from these events. On loading, the
modifications still in force are replayed on a fresh metaContainer, then each
value is written back through its description, only if it is valid.
Format 2 since explanations are recalculated; a format 1 file (#psi + a text
#trace) is still read. No block is serialized: the file stays readable and
editable by hand.

💾 Two files, three layers (customization and record kept apart):
  1. the designer's model: descriptionForAXPL of the class;
  2. the form customization: the Ψ modifications (events), shared by all
     records of this class
     (customizationStonString / applyCustomizationString:);
  3. the record: the values only, keyed by the field's fixed identifier
     (#axplId → value), format 3 (dossierStonString).
Loading follows this order (for:customization: then the values:
fromDossierString:customization:). An old record (formats 1 and 2, all in
one file) is taken over: with no saved customization, its Ψ modifications
become the customization; otherwise the saved customization wins and its
values are carried over by identifier (notCarriedLabels: those that have no
field any more). stonString remains the full export into a single file
(format 2).""
"
Class {
	#name : 'AXPLFramework',
	#superclass : 'Object',
	#instVars : [
		'targetObject',
		'metaContainer',
		'psiEngine',
		'notCarriedLabels',
		'migrated'
	],
	#category : 'AXPL-Core',
	#package : 'AXPL-Core'
}

{ #category : 'instance creation' }
AXPLFramework class >> for: anObject [
	^ self new targetObject: anObject; yourself
]

{ #category : 'instance creation' }
AXPLFramework class >> for: anObject customization: aStringOrNil [
	"Layers 1 and 2: the designer's model, then the saved customization
	(nil: none)."
	| framework |
	framework := self for: anObject.
	aStringOrNil ifNotNil: [ framework applyCustomizationString: aStringOrNil ].
	^ framework
]

{ #category : 'persistence' }
AXPLFramework class >> customizationFormat [
	^ 'AXPL-personnalisation'
]

{ #category : 'persistence' }
AXPLFramework class >> dossierFormatVersion [
	"3: the record holds only the values, keyed by field identifier."
	^ 3
]

{ #category : 'persistence' }
AXPLFramework class >> parse: aString [
	^ [ STON fromString: aString ]
		on: Error
		do: [ :err | Error signal: 'Fichier illisible : ' , err messageText ]
]

{ #category : 'persistence' }
AXPLFramework class >> classNamed: aName [
	| class |
	class := Smalltalk globals at: aName asSymbol ifAbsent: [ nil ].
	(class isClass and: [ class respondsTo: #descriptionForAXPL ])
		ifFalse: [ Error signal: 'Classe inconnue ou sans descriptionForAXPL : ' , aName printString ].
	^ class
]

{ #category : 'persistence' }
AXPLFramework class >> fromDossierString: aDossierString customization: aCustomizationStringOrNil [
	"💾 Opens a record in layer order: designer's model, customization, then
	values. A format 1 or 2 record (all in one file) is taken over (see the
	class comment); migrated says so."
	| data class framework |
	data := self parse: aDossierString.
	((data isKindOf: Dictionary) and: [ (data at: #format ifAbsent: [ nil ]) = 'AXPL' ])
		ifFalse: [ Error signal: 'Ce fichier n''est pas un dossier AXPL.' ].
	(data at: #version ifAbsent: [ nil ]) = self dossierFormatVersion
		ifFalse: [ ^ self migrate: aDossierString customization: aCustomizationStringOrNil ].
	class := self classNamed: (data at: #class).
	framework := self for: class new customization: aCustomizationStringOrNil.
	framework restoreValuesById: (data at: #values ifAbsent: [ Dictionary new ]).
	^ framework
]

{ #category : 'persistence' }
AXPLFramework class >> migrate: anOldDossierString customization: aCustomizationStringOrNil [
	"Takes over a format 1 or 2 record. With no customization, its own Ψ
	modifications become it. With a customization, the latter wins: each value
	goes to the field with the same identifier; those whose field no longer
	exists, or refuses them, are noted (notCarriedLabels)."
	| old framework |
	old := self fromStonString: anOldDossierString.
	aCustomizationStringOrNil ifNil: [ ^ old beMigrated; yourself ].
	framework := self for: old targetObject class new customization: aCustomizationStringOrNil.
	framework beMigrated.
	old metaContainer children do: [ :desc |
		(desc isKindOf: SRPasswordDescription) ifFalse: [
			(desc read: old targetObject) ifNotNil: [ :value |
				(framework psiEngine descriptionWithId: desc axplId)
					ifNil: [ framework noteNotCarried: desc label ]
					ifNotNil: [ :target |
						(target validationMessageFor: value)
							ifNil: [ target write: value to: framework targetObject ]
							ifNotNil: [ framework noteNotCarried: desc label ] ] ] ] ].
	^ framework
]

{ #category : 'persistence' }
AXPLFramework >> beMigrated [
	migrated := true
]

{ #category : 'persistence' }
AXPLFramework >> isMigrated [
	"True if this record comes from an old file (formats 1 or 2)."
	^ migrated = true
]

{ #category : 'persistence' }
AXPLFramework >> noteNotCarried: aLabel [
	notCarriedLabels ifNil: [ notCarriedLabels := OrderedCollection new ].
	notCarriedLabels add: aLabel
]

{ #category : 'persistence' }
AXPLFramework >> notCarriedLabels [
	"The fields of an old record whose value could not be carried over."
	^ (notCarriedLabels ifNil: [ #() ]) asArray
]

{ #category : 'persistence' }
AXPLFramework >> applyCustomizationString: aString [
	"Layer 2: replays the customization on the designer's model. It must come
	before any other modification and target the same class."
	| data |
	data := self class parse: aString.
	((data isKindOf: Dictionary) and: [ (data at: #format ifAbsent: [ nil ]) = self class customizationFormat ])
		ifFalse: [ Error signal: 'Ce fichier n''est pas une personnalisation AXPL.' ].
	(data at: #class) asSymbol = targetObject class name
		ifFalse: [ Error signal: 'Cette personnalisation est celle de ' , (data at: #class) asString
			, ', pas de ' , targetObject class name , '.' ].
	psiEngine events ifNotEmpty: [
		Error signal: 'La personnalisation se charge sur le modèle du concepteur, avant toute autre modification.' ].
	psiEngine restoreEvents: (data at: #events ifAbsent: [ #() ])
]

{ #category : 'persistence' }
AXPLFramework >> customizationSnapshot [
	^ Dictionary new
		at: #format put: self class customizationFormat;
		at: #version put: 2;
		at: #class put: targetObject class name;
		at: #events put: psiEngine events;
		yourself
]

{ #category : 'persistence' }
AXPLFramework >> customizationStonString [
	"💾 The form customization: the Ψ modifications, without values."
	^ STON toStringPretty: self customizationSnapshot
]

{ #category : 'persistence' }
AXPLFramework >> dossierSnapshot [
	^ Dictionary new
		at: #format put: 'AXPL';
		at: #version put: self class dossierFormatVersion;
		at: #class put: targetObject class name;
		at: #values put: self savedValuesById;
		yourself
]

{ #category : 'persistence' }
AXPLFramework >> dossierStonString [
	"💾 The record: the values only, keyed by field identifier."
	^ STON toStringPretty: self dossierSnapshot
]

{ #category : 'persistence' }
AXPLFramework >> savedValuesById [
	"#axplId → value: renaming the field does not lose its value."
	| values |
	values := Dictionary new.
	metaContainer children do: [ :desc |
		(desc isKindOf: SRPasswordDescription) ifFalse: [
			(desc read: targetObject) ifNotNil: [ :value | values at: desc axplId put: value ] ] ].
	^ values
]

{ #category : 'persistence' }
AXPLFramework >> restoreValuesById: aDictionary [
	"Layer 3: each value goes to the field with this identifier, if it is valid;
	a value without a field (removed by the customization) is noted."
	| byId |
	"An index of the fields: looking them up one by one cost the square of their number."
	byId := Dictionary new.
	metaContainer children do: [ :each | byId at: each axplId put: each ].
	aDictionary keysAndValuesDo: [ :id :value |
		(byId at: id asSymbol ifAbsent: [ nil ])
			ifNil: [ self noteNotCarried: (psiEngine lastLabelOfId: id) ]
			ifNotNil: [ :desc |
				(desc validationMessageFor: value)
					ifNil: [ desc write: value to: targetObject ]
					ifNotNil: [ self noteNotCarried: desc label ] ] ]
]

{ #category : 'persistence' }
AXPLFramework class >> write: aString to: aFileReference [
	| file |
	file := aFileReference asFileReference.
	file parent ensureCreateDirectory.
	file ensureDelete.
	file writeStreamDo: [ :stream | stream nextPutAll: aString ].
	^ file
]

{ #category : 'accessing' }
AXPLFramework >> metaContainer [
	^ metaContainer
]

{ #category : 'accessing' }
AXPLFramework >> psiEngine [
	"Ψ: a single instance per target, created once in targetObject: and never
	recreated between two calls to visibleFieldsAt:."
	^ psiEngine
]

{ #category : 'accessing' }
AXPLFramework >> targetObject [
	^ targetObject
]

{ #category : 'accessing' }
AXPLFramework >> targetObject: anObject [
	targetObject := anObject.
	metaContainer := anObject class descriptionForAXPL.
	psiEngine := AXPLReflexivityEngine new
		metaContainer: metaContainer;
		yourself
]

{ #category : 'private' }
AXPLFramework >> builderAt: aLevelSymbol [
	^ AXPLFormBuilder new
		targetObject: targetObject;
		userLevel: aLevelSymbol;
		metaContainer: metaContainer;
		yourself
]

{ #category : 'building' }
AXPLFramework >> hiddenFieldsAt: aLevelSymbol [
	"② The exact complement of visibleFieldsAt:: the fields hidden at this level,
	to be able to explain to the user what they do not see."
	| builder |
	builder := self builderAt: aLevelSymbol.
	^ metaContainer children reject: [ :d | builder canUserSee: d ]
]

{ #category : 'building' }
AXPLFramework >> visibleFieldsAt: aLevelSymbol [
	"① The filtered list of descriptions visible at this level, ready to be
	passed to visit: on any concrete AXPLVisitor (Spec2, JSON, or a future
	visitor)."
	^ (self builderAt: aLevelSymbol) build
]

{ #category : 'persistence' }
AXPLFramework class >> formatVersion [
	"2: the modifications are complete events (#events) from which the trace is
	calculated. 1: modifications in force (#psi) and a text trace (#trace),
	still readable."
	^ 2
]

{ #category : 'persistence' }
AXPLFramework class >> readableVersions [
	^ #( 1 2 )
]

{ #category : 'persistence' }
AXPLFramework class >> fromStonString: aString [
	"💾 Rebuilds a facade (object + form modified by Ψ) from a save produced by
	#stonString. A format 3 record (values only) is read too, on the
	designer's model."
	| data class framework |
	data := self parse: aString.
	((data isKindOf: Dictionary) and: [ (data at: #version ifAbsent: [ nil ]) = self dossierFormatVersion ])
		ifTrue: [ ^ self fromDossierString: aString customization: nil ].
	((data isKindOf: Dictionary) and: [ (data at: #format ifAbsent: [ nil ]) = 'AXPL' ])
		ifFalse: [ Error signal: 'Ce fichier n''est pas une sauvegarde AXPL.' ].
	(self readableVersions includes: (data at: #version ifAbsent: [ nil ]))
		ifFalse: [ Error signal: 'Version de sauvegarde non prise en charge : '
			, (data at: #version ifAbsent: [ nil ]) printString ].
	class := Smalltalk globals at: (data at: #class) asSymbol ifAbsent: [ nil ].
	(class isClass and: [ class respondsTo: #descriptionForAXPL ])
		ifFalse: [ Error signal: 'Classe inconnue ou sans descriptionForAXPL : '
			, (data at: #class) printString ].
	framework := self for: class new.
	framework restoreFrom: data.
	^ framework
]

{ #category : 'persistence' }
AXPLFramework class >> loadFrom: aFileReference [
	^ self fromStonString: aFileReference asFileReference contents
]

{ #category : 'persistence' }
AXPLFramework >> restoreFrom: aDictionary [
	(aDictionary at: #version ifAbsent: [ 1 ]) = 1
		ifTrue: [
			psiEngine
				restoreChanges: (aDictionary at: #psi ifAbsent: [ #() ])
				legacyTrace: (aDictionary at: #trace ifAbsent: [ #() ]) ]
		ifFalse: [ psiEngine restoreEvents: (aDictionary at: #events ifAbsent: [ #() ]) ].
	(aDictionary at: #values) keysAndValuesDo: [ :label :value |
		(psiEngine readDescription: label) ifNotNil: [ :desc |
			(desc validationMessageFor: value) ifNil: [ desc write: value to: targetObject ] ] ]
]

{ #category : 'persistence' }
AXPLFramework >> saveTo: aFileReference [
	"💾 Writes the record (replaces the file if it exists)."
	| file |
	^ self class write: self stonString to: aFileReference
]

{ #category : 'persistence' }
AXPLFramework >> savedValues [
	"label → value, for each described field that has a value. Going through the
	descriptions (and not the instance variables) also covers the fields
	created by Ψ, stored in #properties."
	| values |
	values := Dictionary new.
	metaContainer children do: [ :desc |
		(desc isKindOf: SRPasswordDescription) ifFalse: [
			(desc read: targetObject) ifNotNil: [ :value | values at: desc label put: value ] ] ].
	^ values
]

{ #category : 'persistence' }
AXPLFramework >> snapshot [
	^ Dictionary new
		at: #format put: 'AXPL';
		at: #version put: self class formatVersion;
		at: #class put: targetObject class name;
		at: #values put: self savedValues;
		at: #events put: psiEngine events;
		yourself
]

{ #category : 'persistence' }
AXPLFramework >> stonString [
	^ STON toStringPretty: self snapshot
]

{ #category : 'building' }
AXPLFramework >> hiddenFieldsIn: anAXPLContext [
	"② The fields hidden in this context (complement of visibleFieldsIn:);
	anAXPLContext reasonForHiding: says why."
	^ anAXPLContext hidden: metaContainer children
]

{ #category : 'building' }
AXPLFramework >> visibleFieldsIn: anAXPLContext [
	"The fields shown in this context (AXPLContext and its subclasses), in form
	order, Ψ fields included."
	^ anAXPLContext filter: metaContainer children
]
