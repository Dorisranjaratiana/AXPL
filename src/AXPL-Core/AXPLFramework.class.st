"
""Façade d'entrée du framework AXPL. Cache l'assemblage manuel de ① et Ψ
qu'un utilisateur du framework devait jusqu'ici refaire à la main à
chaque point d'intégration (AXPLFormApp, les tests...) :
dériver le metaContainer depuis targetObject class descriptionForAXPL,
construire un AXPLFormBuilder pour filtrer par niveau, et créer UNE
instance d'AXPLReflexivityEngine par cible — jamais recréée entre les
re-rendus, comme le veut le commentaire de classe d'AXPLReflexivityEngine
lui-même (jusqu'ici un vœu pieux : rien ne l'imposait vraiment).

Ne construit PAS le visiteur à la place de l'appelant : tous les
visiteurs se créent par AXPLVisitor class >> on:level:, mais chaque cible
peut demander en plus ce qui lui est propre (AXPLSpecVisitor : un
presenter Spec2 pour ses fabriques de widgets). La façade s'arrête donc
à visibleFieldsAt:, qui renvoie une Collection de descriptions prête à
être passée à visit: sur n'importe quel AXPLVisitor concret.

💾 Sauvegarde STON (saveTo: / loadFrom:, stonString / fromStonString:) :
un dossier = la classe de l'objet, ses valeurs lues PAR LES DESCRIPTIONS
(label → valeur ; les mots de passe ne sont jamais écrits en clair), les
toute l'histoire des modifications Ψ (psiEngine events : chaque
modification avec sa date, son auteur, l'ancienne et la nouvelle valeur,
et les annulations). La trace n'est pas écrite à part : elle se recalcule
à partir de ces événements. Au chargement, les modifications encore
actives sont rejouées sur un metaContainer neuf, puis chaque valeur est
réécrite par sa description — seulement si elle est valide.
Format 2 depuis l'explication recalculée ; un fichier au format 1 (#psi +
#trace en texte) se lit toujours. Aucun bloc n'est sérialisé : le fichier
reste lisible et modifiable à la main.

💾 Deux fichiers, trois couches (personnalisation et dossier séparés) :
  1. le modèle du concepteur : descriptionForAXPL de la classe ;
  2. la personnalisation du formulaire : les modifications Ψ (events),
     commune à tous les dossiers de cette classe
     (customizationStonString / applyCustomizationString:) ;
  3. le dossier : les valeurs seules, rangées par identifiant fixe du
     champ (#axplId → valeur), format 3 (dossierStonString).
On charge dans cet ordre (for:customization: puis les valeurs :
fromDossierString:customization:). Un ancien dossier (formats 1 et 2,
tout dans un fichier) est repris : sans personnalisation enregistrée, ses
modifications Ψ deviennent la personnalisation ; sinon, la personnalisation
enregistrée l'emporte et ses valeurs sont reprises par identifiant
(notCarriedLabels : celles qui n'ont plus de champ). stonString reste
l'export complet en un seul fichier (format 2).""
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
	"Couches 1 et 2 : le modèle du concepteur, puis la personnalisation
	enregistrée (nil : aucune)."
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
	"3 : le dossier ne contient que les valeurs, par identifiant de champ."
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
	"💾 Ouvre un dossier dans l'ordre des couches : modèle du concepteur,
	personnalisation, puis valeurs. Un dossier au format 1 ou 2 (tout dans
	un fichier) est repris (voir le commentaire de classe) ; migrated le dit."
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
	"Reprise d'un dossier au format 1 ou 2. Sans personnalisation, ses
	propres modifications Ψ la deviennent. Avec une personnalisation, elle
	l'emporte : chaque valeur va au champ de même identifiant ; celles dont
	le champ n'existe plus, ou qu'il refuse, sont notées (notCarriedLabels)."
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
	"Vrai si ce dossier vient d'un ancien fichier (formats 1 ou 2)."
	^ migrated = true
]

{ #category : 'persistence' }
AXPLFramework >> noteNotCarried: aLabel [
	notCarriedLabels ifNil: [ notCarriedLabels := OrderedCollection new ].
	notCarriedLabels add: aLabel
]

{ #category : 'persistence' }
AXPLFramework >> notCarriedLabels [
	"Les champs d'un ancien dossier dont la valeur n'a pas pu être reprise."
	^ (notCarriedLabels ifNil: [ #() ]) asArray
]

{ #category : 'persistence' }
AXPLFramework >> applyCustomizationString: aString [
	"Couche 2 : rejoue la personnalisation sur le modèle du concepteur. Elle
	doit venir avant toute autre modification et viser la même classe."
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
		at: #version put: 1;
		at: #class put: targetObject class name;
		at: #events put: psiEngine events;
		yourself
]

{ #category : 'persistence' }
AXPLFramework >> customizationStonString [
	"💾 La personnalisation du formulaire : les modifications Ψ, sans valeur."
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
	"💾 Le dossier : les valeurs seules, par identifiant de champ."
	^ STON toStringPretty: self dossierSnapshot
]

{ #category : 'persistence' }
AXPLFramework >> savedValuesById [
	"#axplId → valeur : un renommage du champ ne perd pas sa valeur."
	| values |
	values := Dictionary new.
	metaContainer children do: [ :desc |
		(desc isKindOf: SRPasswordDescription) ifFalse: [
			(desc read: targetObject) ifNotNil: [ :value | values at: desc axplId put: value ] ] ].
	^ values
]

{ #category : 'persistence' }
AXPLFramework >> restoreValuesById: aDictionary [
	"Couche 3 : chaque valeur va au champ de cet identifiant, si elle est
	valide ; une valeur sans champ (personnalisation qui l'a retiré) est notée."
	| byId |
	"Un index des champs : les chercher un par un coûtait le carré de leur nombre."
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
	"Ψ — une seule instance par cible, créée une fois dans targetObject:
	et jamais recréée entre deux appels à visibleFieldsAt:."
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
	"② — le complément exact de visibleFieldsAt: : les champs masqués à ce
	niveau, pour pouvoir expliquer à l'utilisateur ce qu'il ne voit pas."
	| builder |
	builder := self builderAt: aLevelSymbol.
	^ metaContainer children reject: [ :d | builder canUserSee: d ]
]

{ #category : 'building' }
AXPLFramework >> visibleFieldsAt: aLevelSymbol [
	"① — la liste filtrée de descriptions visibles à ce niveau, prête à
	être passée à visit: sur n'importe quel AXPLVisitor concret (Spec2,
	JSON, ou un futur visiteur)."
	^ (self builderAt: aLevelSymbol) build
]

{ #category : 'persistence' }
AXPLFramework class >> formatVersion [
	"2 : les modifications sont des événements complets (#events) dont la
	trace est calculée. 1 : modifications actives (#psi) et trace en texte
	(#trace), toujours lisible."
	^ 2
]

{ #category : 'persistence' }
AXPLFramework class >> readableVersions [
	^ #( 1 2 )
]

{ #category : 'persistence' }
AXPLFramework class >> fromStonString: aString [
	"💾 Reconstruit une façade (objet + formulaire modifié par Ψ) depuis
	une sauvegarde produite par #stonString. Un dossier au format 3
	(valeurs seules) se lit aussi, sur le modèle du concepteur."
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
	"💾 Écrit le dossier (remplace le fichier s'il existe)."
	| file |
	^ self class write: self stonString to: aFileReference
]

{ #category : 'persistence' }
AXPLFramework >> savedValues [
	"label → valeur, pour chaque champ décrit ayant une valeur. Passer
	par les descriptions (et pas par les variables d'instance) couvre
	aussi les champs créés par Ψ, rangés dans #properties."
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
	"② Les champs masqués dans ce contexte (complément de visibleFieldsIn:) ;
	anAXPLContext reasonForHiding: dit pourquoi."
	^ anAXPLContext hidden: metaContainer children
]

{ #category : 'building' }
AXPLFramework >> visibleFieldsIn: anAXPLContext [
	"Les champs montrés dans ce contexte (AXPLContext et ses
	sous-classes), dans l'ordre du formulaire, champs Ψ compris."
	^ anAXPLContext filter: metaContainer children
]
