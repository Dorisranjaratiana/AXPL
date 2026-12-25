"
Reflexive action (Ψ) scenario, executable.

Situation: the ClientHopital patient record is in service. An epidemic breaks
out. The head physician (Expert level) adapts the form WHILE the application is
running, without touching the code of ClientHopital, without recompiling or
restarting. The nurse (Simple level) sees the new form at once. At the end of
the epidemic, everything is undone.

  1. Introspection ③    : what does the nurse see? at what level is « Allergies »?
  2. Intercession ⑥②    : create « Statut infectieux » (Simple), with one explanation per level
  3. Intercession ⑨     : make « Allergies » visible from the Simple level
  4. Intercession ④⑤    : rename it « Risques allergiques » and adapt its explanation
  5. Effect ①           : the nurse sees 2 more fields and types (values validated by SimpleRene)
  6. Trace [t]          : each intercession is timestamped
  7. Saving 💾          : the reloaded record has the same form and the same values
  8. Explanation ②      : in the reopened record, « Pourquoi ce champ ? » on
                          « Risques allergiques » tells, from the trace, that it
                          changed level and name, and when
  9. Undo ↶             : end of the epidemic, the form is again that of the code

Run it and read the story:
	AXPLReflexiveScenario run log.
See the result in the window (steps 1 to 8, then opening the reopened record at
the Simple level; « Pourquoi ce champ ? » on « Risques allergiques » shows the
same explanation there):
	AXPLReflexiveScenario demo.
"
Class {
	#name : 'AXPLReflexiveScenario',
	#superclass : 'Object',
	#instVars : [
		'framework',
		'log',
		'initialSimpleCount',
		'reloaded',
		'whyText'
	],
	#category : 'AXPL-Scenarios',
	#package : 'AXPL-Scenarios'
}

{ #category : 'running' }
AXPLReflexiveScenario class >> demo [
	"Plays the epidemic (without undoing it), writes the story in the Transcript and
	opens the window at the Simple level: the modified form is visible."
	| scenario |
	scenario := self new.
	scenario runEpidemic.
	scenario log do: [ :line | Transcript show: line; cr ].
	^ AXPLFormApp openOn: scenario reloaded level: #simple
]

{ #category : 'running' }
AXPLReflexiveScenario class >> run [
	^ self new run; yourself
]

{ #category : 'accessing' }
AXPLReflexiveScenario >> framework [
	^ framework
]

{ #category : 'initialization' }
AXPLReflexiveScenario >> initialize [
	super initialize.
	framework := AXPLFramework for: ClientHopital new.
	framework psiEngine author: 'médecin-chef'.
	log := OrderedCollection new
]

{ #category : 'accessing' }
AXPLReflexiveScenario >> log [
	^ log
]

{ #category : 'accessing' }
AXPLReflexiveScenario >> reloaded [
	"The record saved then reopened at step 7."
	^ reloaded
]

{ #category : 'accessing' }
AXPLReflexiveScenario >> whyText [
	"What « Pourquoi ce champ ? » answers at step 8, in the reopened record."
	^ whyText
]

{ #category : 'accessing' }
AXPLReflexiveScenario >> psi [
	^ framework psiEngine
]

{ #category : 'running' }
AXPLReflexiveScenario >> run [
	self runEpidemic.
	self step9EndOfEpidemic
]

{ #category : 'running' }
AXPLReflexiveScenario >> runEpidemic [
	self
		step1Introspection;
		step2CreateField;
		step3ChangeLevel;
		step4Rename;
		step5NurseSeesTheNewForm;
		step6Trace;
		step7SaveAndReload;
		step8WhyThisField
]

{ #category : 'private' }
AXPLReflexiveScenario >> say: aString [
	log add: aString
]

{ #category : 'private' }
AXPLReflexiveScenario >> simpleLabels [
	^ (framework visibleFieldsAt: #simple) collect: [ :desc | desc label ]
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step1Introspection [
	initialSimpleCount := self simpleLabels size.
	self say: '1. Introspection - l''infirmière (Simple) voit ' , initialSimpleCount printString
		, ' champs : ' , (', ' join: self simpleLabels) , '.'.
	self say: '   « Allergies » est un champ ' , (self psi typeOf: 'Allergies') name
		, ' du niveau ' , (self psi levelOf: 'Allergies') , ' : l''infirmière ne le voit pas.'
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step2CreateField [
	self psi
		createSelectionField: 'Statut infectieux'
		options: #( 'Non testé' 'Négatif' 'Positif' )
		level: #simple
		explanation: 'À renseigner à chaque admission pendant l''épidémie.'.
	self psi
		updateExplanation: 'Statut infectieux'
		forLevel: #expert
		with: 'Test PCR de moins de 48 h ; Positif impose l''isolement (protocole épidémie).'.
	self say: '2. Intercession ⑥ - le médecin-chef crée « Statut infectieux » (niveau Simple), avec son explication ②.'
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step3ChangeLevel [
	self psi setLevel: #simple ofDescription: 'Allergies'.
	self say: '3. Intercession ⑨ - « Allergies » devient visible dès le niveau Simple.'
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step4Rename [
	self psi relabelDescription: 'Allergies' to: 'Risques allergiques'.
	self psi
		updateExplanation: 'Risques allergiques'
		forLevel: #simple
		with: 'Signalez toute allergie connue : médicaments, latex, aliments.'.
	self say: '4. Intercession ④⑤ - « Allergies » est renommé « Risques allergiques », son explication Simple est adaptée.'
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step5NurseSeesTheNewForm [
	| patient |
	patient := framework targetObject.
	(self psi readDescription: 'Statut infectieux') write: 'Positif' to: patient.
	(self psi readDescription: 'Risques allergiques') write: 'Pénicilline' to: patient.
	self say: '5. Effet ① - sans redémarrer, l''infirmière voit ' , self simpleLabels size printString
		, ' champs (' , initialSimpleCount printString , ' avant) et saisit « Positif » et « Pénicilline ».'.
	self say: '   Au survol de « Statut infectieux », elle lit : '
		, (self psi explanationOf: 'Statut infectieux' forLevel: #simple)
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step6Trace [
	self say: '6. Trace [t] - ' , self psi traceLog size printString , ' intercessions horodatées :'.
	self psi traceLog do: [ :entry |
		self say: '   ' , entry key asTime printString , '  ' , entry value ]
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step7SaveAndReload [
	reloaded := AXPLFramework fromStonString: framework stonString.
	self say: '7. Sauvegarde 💾 - le dossier rechargé a ' , (reloaded visibleFieldsAt: #simple) size printString
		, ' champs au niveau Simple ; Statut infectieux = '
		, ((reloaded psiEngine readDescription: 'Statut infectieux') read: reloaded targetObject) , '.'
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step8WhyThisField [
	"② The explanation is not written separately: « Pourquoi ce champ ? »
	recalculates it from the reloaded events, with their original dates."
	| app command |
	app := AXPLFormApp new.
	app framework: reloaded.
	app levelDropList selectItem: #simple.
	command := AXPLExplainFieldCommand on: (reloaded psiEngine readDescription: 'Risques allergiques').
	command context: app.
	whyText := command explanationText.
	self say: '8. Explication ② - dans le dossier rouvert, l''infirmière demande « Pourquoi ce champ ? » sur « Risques allergiques » :'.
	whyText lines do: [ :line | self say: '   ' , line ]
]

{ #category : 'steps' }
AXPLReflexiveScenario >> step9EndOfEpidemic [
	| count |
	count := 0.
	[ self psi canUndo ] whileTrue: [
		self psi undoLast.
		count := count + 1 ].
	self say: '9. Annulation ↶ - fin de l''épidémie : ' , count printString
		, ' intercessions annulées, l''infirmière revoit ' , self simpleLabels size printString , ' champs.'
]
