"
The actions of the AXΨL window are Commander2 commands (CmCommand), from which
Spec builds the menus
(AXPLFormApp class >> buildCommandsGroupWith:forRoot:). The context of a
command is the AXPLFormApp window.

	AXPLCommand                      abstract
	 ├─ AXPLOpenDossierCommand, AXPLSaveCommand, AXPLSaveAsCommand,
	 │  AXPLResetCommand, AXPLCloseCommand                          (Fichier menu)
	 ├─ AXPLPsiCreateFieldCommand, AXPLPsiUndoCommand, AXPLTraceCommand (Ψ menu)
	 ├─ AXPLGuideCommand, AXPLAboutCommand                          (Aide menu)
	 └─ AXPLFieldCommand              abstract: generated from a description
	     ├─ AXPLExplainFieldCommand          Pourquoi ce champ ?
	     ├─ AXPLRelabelFieldCommand          Renommer… (Ψ)
	     ├─ AXPLChangeLevelFieldCommand      Changer le niveau… (Ψ)
	     ├─ AXPLToggleRequiredFieldCommand   Rendre obligatoire / facultatif (Ψ)   except check boxes
	     ├─ AXPLEditOptionsFieldCommand      Modifier les options… (Ψ)             choice fields
	     ├─ AXPLEditExplanationFieldCommand  Modifier l'explication… (Ψ)
	     ├─ AXPLReviewExplanationFieldCommand Marquer comme revu (Ψ)               greyed if nothing to review
	     └─ AXPLRemoveFieldCommand           Supprimer (Ψ)

The same commands are used everywhere, and Spec builds each place where they
are found:
  - the Dossier / Champs / Ψ menu bar (asMenuBarPresenter);
  - the right-click menu on a field (actions: of the label and the input
    field);
  - the buttons of the window (asButtonPresenter) and the menu of the Ψ button
    (asMenuPresenter);
  - the keyboard shortcuts (defaultShortcutKey, installed by actions:).
"
Class {
	#name : 'AXPLCommand',
	#superclass : 'CmCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLCommand class >> defaultShortcutKey [
	"The keyboard shortcut of the command (nil: none). Spec shows it in the menus
	and installs it in the window."
	^ nil
]

{ #category : 'accessing' }
AXPLCommand class >> defaultIconName [
	"The icon of the command (nil: none), shown by the menus and buttons that Spec
	builds."
	^ nil
]

{ #category : 'testing' }
AXPLCommand class >> isAbstract [
	^ self == AXPLCommand
]

{ #category : 'accessing' }
AXPLCommand >> app [
	"The AXPLFormApp window the command acts on."
	^ self context
]

{ #category : 'converting' }
AXPLCommand >> asSpecCommand [
	"The command as Spec uses it, with its keyboard shortcut."
	| specCommand |
	specCommand := super asSpecCommand.
	self class defaultShortcutKey ifNotNil: [ :key | specCommand shortcutKey: key ].
	self class defaultIconName ifNotNil: [ :icon | specCommand iconName: icon ].
	^ specCommand
]

{ #category : 'testing' }
AXPLCommand >> isPsiAvailable [
	^ self app notNil and: [ self app isPsiAvailable ]
]

{ #category : 'testing' }
AXPLCommand class >> isPsi [
	"A Ψ (reflexivity) command is only shown at the most privileged level:
	elsewhere it is hidden, not merely greyed out, in the menus, the toolbar and
	the right-click menu."
	^ false
]
