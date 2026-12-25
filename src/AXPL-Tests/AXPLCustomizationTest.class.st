"
Tests of the separation between the form customization and the patient record
(point 12):
- two files: personnalisation/<Class>.ston (Ψ modifications) and one file per
  record (values only, by field identifier);
- loading is done in order: designer's model, customization, values;
- the customization is shared by the records of the class;
- old records (formats 1 and 2, all in one file) are taken over;
- a customization changed elsewhere is not overwritten without saying so.
Everything happens in an in-memory file system.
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
	"A new window on an empty record, as at start-up: the fresh form receives the
	saved customization."
	| other |
	other := self newApp.
	other targetObject: ClientHopital new.
	other loadSavedCustomization.
	^ other
]

{ #category : 'private' }
AXPLCustomizationTest >> answering: anAnswer during: aBlock [
	"Answers any question during aBlock; returns the messages seen."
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
	"A record from before the separation: Ψ modifications and values together."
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
	"The customization is not a record."
	self assert: app dossierNames equals: #( 'patient1' )
]

{ #category : 'tests - chargement' }
AXPLCustomizationTest >> testOnChargeLeModeleLaPersonnalisationPuisLesValeurs [
	"The value of a field created by Ψ or renamed can only be read once the
	customization is applied: the order of the layers matters."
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
	"A new patient, in a new window: same form."
	deuxieme := self freshWindow.
	self assert: (deuxieme psiEngine readDescription: 'Note interne') notNil.
	deuxieme targetObject nom: 'Rabe'.
	deuxieme saveDossierAs: 'patient2'.
	"The form changes in record 2: record 1 sees it too."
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
	"The customization removed a field since the record was saved."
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
	"Format 2, without a saved customization: its Ψ modifications become those of
	the form, at the next save."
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
	"The old record has its own modifications; the saved customization wins. Its
	values go to the fields with the same identifier; that of a field only it
	had is reported."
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
	"Another window changes the form and saves it."
	app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
	app saveDossierAs: 'patient1'.
	"The window opened earlier wants to save: it is asked, and ""no"" keeps the saved
	customization."
	self assert: ancienne customizationChangedElsewhere.
	messages := self answering: false during: [ ancienne writeDossierNamed: 'patient2' ].
	self assert: (messages first includesSubstring: 'modifiée ailleurs').
	self deny: (directory / 'patient2.ston') exists.
	self assert: (self freshWindow psiEngine readDescription: 'Note interne') notNil.
	"""Yes"" replaces it."
	self answering: true during: [ ancienne writeDossierNamed: 'patient2' ].
	self assert: (directory / 'patient2.ston') exists.
	self assert: (self freshWindow psiEngine readDescription: 'Note interne') isNil
]

{ #category : 'tests - garde' }
AXPLCustomizationTest >> testUneSuiteDeLaPersonnalisationNestPasUnConflit [
	"Adding modifications to the loaded customization is not a conflict: it is
	extended."
	app psiEngine createField: 'Note interne' type: SRStringDescription level: #simple.
	app saveDossierAs: 'patient1'.
	app psiEngine relabelDescription: 'Note interne' to: 'Remarques'.
	self deny: app customizationChangedElsewhere.
	self assert: (self answering: true during: [ app saveDossierAs: 'patient1' ]) isEmpty
]
