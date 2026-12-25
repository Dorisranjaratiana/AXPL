"
Tests de la séparation entre la personnalisation du formulaire et le
dossier du patient (point 12) :
- deux fichiers : personnalisation/<Classe>.ston (modifications Ψ) et un
  fichier par dossier (valeurs seules, par identifiant de champ) ;
- le chargement se fait dans l'ordre : modèle du concepteur,
  personnalisation, valeurs ;
- la personnalisation est commune aux dossiers de la classe ;
- les anciens dossiers (formats 1 et 2, tout en un fichier) sont repris ;
- une personnalisation changée ailleurs n'est pas écrasée sans le dire.
Tout se passe dans un système de fichiers en mémoire.
"
Class {
	#name : 'AXPLCustomizationTest',
	#superclass : 'TestCase',
	#instVars : [
		'directory',
		'app',
		'client'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLCustomizationTest >> setUp [
	super setUp.
	directory := FileSystem memory / 'dossiers'.
	client := ClientHopital new.
	app := self newApp.
	app targetObject: client
]

{ #category : 'private' }
AXPLCustomizationTest >> newApp [
	^ AXPLFormApp new
		dossiersDirectory: directory;
		yourself
]

{ #category : 'private' }
AXPLCustomizationTest >> freshWindow [
	"Une nouvelle fenêtre sur un dossier vide, comme au démarrage : le
	formulaire neuf reçoit la personnalisation enregistrée."
	| other |
	other := self newApp.
	other targetObject: ClientHopital new.
	other loadSavedCustomization.
	^ other
]

{ #category : 'private' }
AXPLCustomizationTest >> answering: anAnswer during: aBlock [
	"Répond à toute question pendant aBlock ; rend les messages vus."
	| messages |
	messages := OrderedCollection new.
	aBlock
		on: ProvideAnswerNotification
		do: [ :n |
			messages add: n messageText.
			n resume: anAnswer ].
	^ messages
]

{ #category : 'private' }
AXPLCustomizationTest >> oldDossier: aVersion [
	"Un dossier d'avant la séparation : modifications Ψ et valeurs ensemble."
	| framework data |
	framework := AXPLFramework for: ClientHopital new.
	framework psiEngine relabelDescription: 'Nom' to: 'Nom de famille'.
	framework psiEngine createField: 'Note ancienne' type: SRStringDescription level: #simple.
	framework targetObject nom: 'Rakoto'.
	(framework psiEngine readDescription: 'Note ancienne') write: 'à revoir' to: framework targetObject.
	aVersion = 2 ifTrue: [ ^ framework stonString ].
	data := Dictionary new
		at: #format put: 'AXPL';
		at: #version put: 1;
		at: #class put: #ClientHopital;
		at: #values put: framework savedValues;
		at: #psi put: (framework psiEngine changes collect: [ :each |
			each copy removeKey: #at; removeKey: #author; removeKey: #seq; removeKey: #old; removeKey: #new; removeKey: #id; yourself ]);
		at: #trace put: (framework psiEngine traceLog collect: [ :each | { each key. each value } ]) asArray;
		yourself.
	^ STON toString: data
]

{ #category : 'tests - fichiers' }
AXPLCustomizationTest >> testLEnregistrementEcritDeuxFichiers [
	| dossier personnalisation |
	app psiEngine relabelDescription: 'Nom' to: 'Nom de famille'.
	client nom: 'Rakoto'.
	app saveDossierAs: 'patient1'.
	dossier := STON fromString: (directory / 'patient1.ston') contents.
	personnalisation := STON fromString: (directory / 'personnalisation' / 'ClientHopital.ston') contents.
	self assert: (dossier at: #version) equals: 3.
	self assert: ((dossier at: #values) at: #nom) equals: 'Rakoto'.
	self deny: (dossier includesKey: #events).
	self assert: (personnalisation at: #format) equals: 'AXPL-personnalisation'.
	self assert: (personnalisation at: #events) size equals: 1.
	self deny: (personnalisation includesKey: #values).
	self deny: ((directory / 'personnalisation' / 'ClientHopital.ston') contents includesSubstring: 'Rakoto').
	"La personnalisation n'est pas un dossier."
	self assert: app dossierNames equals: #( 'patient1' )
]

{ #category : 'tests - chargement' }
AXPLCustomizationTest >> testOnChargeLeModeleLaPersonnalisationPuisLesValeurs [
	"La valeur d'un champ créé par Ψ ou renommé ne se lit qu'une fois la
	personnalisation appliquée : l'ordre des couches compte."
	| note autre |
	note := app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
	app psiEngine relabelDescription: 'Nom' to: 'Nom de famille'.
	note write: 'Allergie probable' to: client.
	client nom: 'Rakoto'.
	app saveDossierAs: 'patient1'.
	autre := self newApp.
	autre targetObject: ClientHopital new.
	autre openDossier: 'patient1'.
	self assert: ((autre psiEngine readDescription: 'Note interne') read: autre targetObject) equals: 'Allergie probable'.
	self assert: ((autre psiEngine readDescription: 'Nom de famille') read: autre targetObject) equals: 'Rakoto'.
	self assert: autre framework notCarriedLabels isEmpty.
	self deny: autre framework isMigrated
]

{ #category : 'tests - chargement' }
AXPLCustomizationTest >> testLaPersonnalisationEstCommuneAuxDossiers [
	| deuxieme |
	app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
	client nom: 'Rakoto'.
	app saveDossierAs: 'patient1'.
	"Un nouveau patient, dans une nouvelle fenêtre : même formulaire."
	deuxieme := self freshWindow.
	self assert: (deuxieme psiEngine readDescription: 'Note interne') notNil.
	deuxieme targetObject nom: 'Rabe'.
	deuxieme saveDossierAs: 'patient2'.
	"Le formulaire change dans le dossier 2 : le dossier 1 le voit aussi."
	deuxieme psiEngine relabelDescription: 'Note interne' to: 'Remarques'.
	deuxieme saveDossierAs: 'patient2'.
	app openDossier: 'patient1'.
	self assert: (app psiEngine readDescription: 'Remarques') notNil.
	self assert: app targetObject nom equals: 'Rakoto'
]

{ #category : 'tests - chargement' }
AXPLCustomizationTest >> testUnNouveauDossierPartDuFormulairePersonnalise [
	app psiEngine setLevel: #simple ofDescription: 'Allergies'.
	app saveDossierAs: 'patient1'.
	client nom: 'Rakoto'.
	app resetInterface.
	self assert: (app psiEngine levelOf: 'Allergies') equals: #simple.
	self assert: app targetObject nom equals: ''.
	self assert: app currentDossierName isNil
]

{ #category : 'tests - chargement' }
AXPLCustomizationTest >> testSansPersonnalisationLeDossierSOuvreSurLeModele [
	| framework |
	client nom: 'Rakoto'.
	framework := AXPLFramework
		fromDossierString: (AXPLFramework for: client) dossierStonString
		customization: nil.
	self assert: framework targetObject nom equals: 'Rakoto'.
	self assert: framework psiEngine events isEmpty
]

{ #category : 'tests - chargement' }
AXPLCustomizationTest >> testUneValeurSansChampEstSignalee [
	"La personnalisation a retiré un champ depuis l'enregistrement du dossier."
	| autre |
	client telephone: '034 00 000 00'.
	app saveDossierAs: 'patient1'.
	app psiEngine removeField: 'Téléphone'.
	app saveDossierAs: 'vide'.
	autre := self newApp.
	autre targetObject: ClientHopital new.
	autre openDossier: 'patient1'.
	self assert: autre framework notCarriedLabels equals: #( 'Téléphone' ).
	self assert: (autre statusLabel label includesSubstring: 'valeurs non reprises')
]

{ #category : 'tests - chargement' }
AXPLCustomizationTest >> testUnePersonnalisationDUneAutreClasseEstRefusee [
	| etudiant |
	etudiant := AXPLFramework for: Etudiant new.
	self
		should: [ AXPLFramework for: ClientHopital new customization: etudiant customizationStonString ]
		raise: Error
]

{ #category : 'tests - reprise' }
AXPLCustomizationTest >> testUnAncienDossierDevientLaPersonnalisation [
	"Format 2, sans personnalisation enregistrée : ses modifications Ψ
	deviennent celles du formulaire, au prochain enregistrement."
	| ouvert |
	(directory / 'ancien.ston') ensureCreateFile; writeStreamDo: [ :s | s nextPutAll: (self oldDossier: 2) ].
	app openDossier: 'ancien'.
	self assert: app framework isMigrated.
	self assert: (app statusLabel label includesSubstring: 'Ancien dossier repris').
	self assert: app targetObject nom equals: 'Rakoto'.
	self assert: ((app psiEngine readDescription: 'Note ancienne') read: app targetObject) equals: 'à revoir'.
	app saveDossierAs: 'ancien'.
	self assert: ((STON fromString: (directory / 'ancien.ston') contents) at: #version) equals: 3.
	ouvert := self newApp.
	ouvert targetObject: ClientHopital new.
	ouvert openDossier: 'ancien'.
	self deny: ouvert framework isMigrated.
	self assert: (ouvert psiEngine readDescription: 'Nom de famille') notNil.
	self assert: ((ouvert psiEngine readDescription: 'Note ancienne') read: ouvert targetObject) equals: 'à revoir'.
	self assert: ouvert psiEngine traceText equals: app psiEngine traceText
]

{ #category : 'tests - reprise' }
AXPLCustomizationTest >> testUnAncienDossierAuFormat1EstRepris [
	(directory / 'v1.ston') ensureCreateFile; writeStreamDo: [ :s | s nextPutAll: (self oldDossier: 1) ].
	app openDossier: 'v1'.
	self assert: app framework isMigrated.
	self assert: app targetObject nom equals: 'Rakoto'.
	self assert: (app psiEngine readDescription: 'Nom de famille') axplId equals: #nom
]

{ #category : 'tests - reprise' }
AXPLCustomizationTest >> testAvecUnePersonnalisationEnregistreeElleLEmporte [
	"L'ancien dossier a ses propres modifications ; la personnalisation
	enregistrée l'emporte. Ses valeurs vont aux champs de même identifiant ;
	celle d'un champ qu'il était seul à avoir est signalée."
	app psiEngine relabelDescription: 'Nom' to: 'Nom de naissance'.
	app saveDossierAs: 'patient1'.
	(directory / 'ancien.ston') ensureCreateFile; writeStreamDo: [ :s | s nextPutAll: (self oldDossier: 2) ].
	app openDossier: 'ancien'.
	self assert: app framework isMigrated.
	self assert: (app psiEngine readDescription: 'Nom de naissance') notNil.
	self assert: (app psiEngine readDescription: 'Note ancienne') isNil.
	self assert: app targetObject nom equals: 'Rakoto'.
	self assert: app framework notCarriedLabels equals: #( 'Note ancienne' ).
	self assert: (app statusLabel label includesSubstring: 'Note ancienne')
]

{ #category : 'tests - garde' }
AXPLCustomizationTest >> testUnePersonnalisationChangeeAilleursNEstPasEcraseeSansLeDire [
	| ancienne messages |
	app saveDossierAs: 'patient1'.
	ancienne := self freshWindow.
	"Une autre fenêtre change le formulaire et l'enregistre."
	app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
	app saveDossierAs: 'patient1'.
	"La fenêtre ouverte plus tôt veut enregistrer : on lui demande, et
	« non » garde la personnalisation enregistrée."
	self assert: ancienne customizationChangedElsewhere.
	messages := self answering: false during: [ ancienne writeDossierNamed: 'patient2' ].
	self assert: (messages first includesSubstring: 'modifiée ailleurs').
	self deny: (directory / 'patient2.ston') exists.
	self assert: (self freshWindow psiEngine readDescription: 'Note interne') notNil.
	"« Oui » la remplace."
	self answering: true during: [ ancienne writeDossierNamed: 'patient2' ].
	self assert: (directory / 'patient2.ston') exists.
	self assert: (self freshWindow psiEngine readDescription: 'Note interne') isNil
]

{ #category : 'tests - garde' }
AXPLCustomizationTest >> testUneSuiteDeLaPersonnalisationNestPasUnConflit [
	"Ajouter des modifications à la personnalisation chargée n'est pas un
	conflit : on la prolonge."
	app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
	app saveDossierAs: 'patient1'.
	app psiEngine relabelDescription: 'Note interne' to: 'Remarques'.
	self deny: app customizationChangedElsewhere.
	self assert: (self answering: true during: [ app saveDossierAs: 'patient1' ]) isEmpty
]
