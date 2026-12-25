"
Tests de Masquer / Afficher par Ψ (point 14) : un champ masqué disparaît
du formulaire à tous les niveaux sans perdre sa valeur ; il se réaffiche ;
la modification est tracée, racontée, annulable et rejouée ; un champ
obligatoire ne peut pas être masqué.
"
Class {
	#name : 'AXPLHideTest',
	#superclass : 'TestCase',
	#instVars : [
		'app',
		'client',
		'engine'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLHideTest >> setUp [
	super setUp.
	client := ClientHopital new.
	app := AXPLFormApp new.
	app targetObject: client.
	app dossiersDirectory: FileSystem memory / 'dossiers'.
	engine := app psiEngine.
	engine author: 'Doris'.
	engine clock: [ DateAndTime year: 2027 month: 3 day: 14 hour: 9 minute: 5 second: 0 ]
]

{ #category : 'private' }
AXPLHideTest >> answering: anAnswer during: aBlock [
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
AXPLHideTest >> visibleLabelsAt: aLevel [
	^ ((app framework visibleFieldsAt: aLevel) collect: [ :each | each label ]) asArray
]

{ #category : 'tests' }
AXPLHideTest >> testUnChampMasqueDisparaitDeTousLesNiveaux [
	engine hide: 'Sexe'.
	AXPLFormBuilder levels do: [ :level |
		self deny: ((self visibleLabelsAt: level) includes: 'Sexe') ].
	self assert: engine hiddenLabels asArray equals: #( 'Sexe' ).
	self assert: (engine readDescription: 'Sexe') notNil
]

{ #category : 'tests' }
AXPLHideTest >> testAfficherLeRemetASaPlaceAvecSaValeur [
	| before |
	before := self visibleLabelsAt: #expert.
	client telephone: '034 00 000 00'.
	engine hide: 'Téléphone'.
	engine show: 'Téléphone'.
	self assert: (self visibleLabelsAt: #expert) equals: before.
	self assert: client telephone equals: '034 00 000 00'.
	self assert: engine hiddenLabels isEmpty
]

{ #category : 'tests' }
AXPLHideTest >> testMasquerDeuxFoisOuAfficherUnChampVisibleNeFaitRien [
	engine show: 'Sexe'.
	engine hide: 'Inconnu'.
	self assert: engine events isEmpty.
	engine hide: 'Sexe'.
	engine hide: 'Sexe'.
	self assert: engine events size equals: 1
]

{ #category : 'tests - refus' }
AXPLHideTest >> testUnChampObligatoireNeSeMasquePas [
	| refusal |
	[ engine hide: 'Nom' ] on: AXPLRefusal do: [ :e | refusal := e messageText ].
	self assert: refusal equals: 'Impossible de masquer « Nom » : ce champ est obligatoire, et on ne pourrait plus le remplir avant d''enregistrer. Rendez-le d''abord facultatif.'.
	self assert: ((self visibleLabelsAt: #simple) includes: 'Nom').
	self assert: engine events isEmpty
]

{ #category : 'tests - refus' }
AXPLHideTest >> testUnChampMasqueNeDevientPasObligatoire [
	engine hide: 'Sexe'.
	self should: [ engine setRequired: true ofDescription: 'Sexe' ] raise: AXPLRefusal.
	self deny: (engine readDescription: 'Sexe') isRequired.
	engine show: 'Sexe'.
	engine setRequired: true ofDescription: 'Sexe'.
	self assert: (engine readDescription: 'Sexe') isRequired
]

{ #category : 'tests' }
AXPLHideTest >> testLHistoireRaconteLeMasquageEtLeRetour [
	| desc sentences |
	desc := engine readDescription: 'Sexe'.
	engine hide: 'Sexe'.
	engine show: 'Sexe'.
	sentences := (engine historySentencesOf: desc) asArray.
	self assert: sentences equals: #( 'masqué à la demande le 14/03/2027 à 09:05' 'réaffiché le 14/03/2027 à 09:05' ).
	self assert: (engine traceText includesSubstring: 'Masqué : Sexe').
	self assert: (engine traceText includesSubstring: 'Affiché : Sexe')
]

{ #category : 'tests' }
AXPLHideTest >> testLesChampsMasquesDisentPourquoi [
	| text |
	engine hide: 'Sexe'.
	app levelDropList selectItem: #expert.
	text := app hiddenFieldsExplanationText: (app framework hiddenFieldsIn: app currentContext).
	self assert: (text includesSubstring: '- Sexe — masqué à la demande (depuis le 14/03/2027 à 09:05 par Doris)')
]

{ #category : 'tests' }
AXPLHideTest >> testLeContexteObligatoiresSeulementDitAussiLaDemande [
	| context |
	engine hide: 'Sexe'.
	context := AXPLContext requiredOnly.
	self assert: (context reasonForHiding: (engine readDescription: 'Sexe')) equals: 'masqué à la demande'
]

{ #category : 'tests' }
AXPLHideTest >> testLeMasquageSAnnule [
	engine hide: 'Sexe'.
	engine undoLast.
	self assert: engine hiddenLabels isEmpty.
	self assert: ((self visibleLabelsAt: #simple) includes: 'Sexe')
]

{ #category : 'tests' }
AXPLHideTest >> testLeMasquageEstRejoueEtLaValeurGardee [
	| autre |
	client telephone: '034 00 000 00'.
	engine hide: 'Téléphone'.
	app saveDossierAs: 'patient1'.
	autre := AXPLFormApp new.
	autre targetObject: ClientHopital new.
	autre dossiersDirectory: app dossiersDirectory.
	autre openDossier: 'patient1'.
	self assert: autre psiEngine hiddenLabels asArray equals: #( 'Téléphone' ).
	self assert: autre targetObject telephone equals: '034 00 000 00'.
	self assert: autre framework notCarriedLabels isEmpty.
	self assert: (AXPLFramework fromStonString: app framework stonString) psiEngine hiddenLabels asArray equals: #( 'Téléphone' )
]

{ #category : 'tests' }
AXPLHideTest >> testLeDeplacementEnjambeUnChampMasque [
	"Sexe est entre Âge et Urgent : masqué, il est enjambé."
	| labels |
	labels := self visibleLabelsAt: #expert.
	self assert: (labels first: 5) equals: #( 'Nom' 'Prénom' 'Âge' 'Sexe' 'Urgent' ).
	engine hide: 'Sexe'.
	engine moveDown: 'Âge'.
	self assert: ((self visibleLabelsAt: #expert) first: 4) equals: #( 'Nom' 'Prénom' 'Urgent' 'Âge' ).
	engine undoLast.
	engine undoLast.
	self assert: (self visibleLabelsAt: #expert) equals: labels
]

{ #category : 'tests - commandes' }
AXPLHideTest >> testLesCommandesMasquerEtAfficher [
	| masquer afficher messages |
	app levelDropList selectItem: #expert.
	masquer := (AXPLHideFieldCommand on: (engine readDescription: 'Sexe')) context: app.
	afficher := app commandNamed: 'Afficher un champ masqué…'.
	self deny: afficher canBeExecuted.
	masquer execute.
	self assert: engine hiddenLabels asArray equals: #( 'Sexe' ).
	afficher := app commandNamed: 'Afficher un champ masqué…'.
	self assert: afficher canBeExecuted.
	self answering: 'Sexe' during: [ afficher execute ].
	self assert: engine hiddenLabels isEmpty.
	"Un champ obligatoire : la commande explique le refus."
	messages := self answering: true during: [ app runPsiHide: 'Nom' ].
	self assert: (messages first includesSubstring: 'Impossible de masquer « Nom »').
	app levelDropList selectItem: #simple.
	self deny: masquer canBeExecuted
]
