"
Ψ: undo the last intercession.
"
Class {
	#name : 'AXPLPsiUndoCommand',
	#superclass : 'AXPLCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLPsiUndoCommand class >> defaultIconName [
	^ #smallUndo
]

{ #category : 'accessing' }
AXPLPsiUndoCommand class >> defaultShortcutKey [
	"Ctrl+Shift+U (Cmd+Shift+U on Mac), ""Undo"": Ctrl+Z and Ctrl+Shift+Z remain the
	undo and redo of typing in a field."
	^ $u meta shift
]

{ #category : 'testing' }
AXPLPsiUndoCommand >> canBeExecuted [
	^ self isPsiAvailable and: [ self app psiEngine canUndo ]
]

{ #category : 'executing' }
AXPLPsiUndoCommand >> execute [
	self app runPsiUndo
]

{ #category : 'initialization' }
AXPLPsiUndoCommand >> initialize [
	super initialize.
	self
		name: 'Annuler Ψ';
		description: 'Ψ : défaire la dernière intercession.'
]

{ #category : 'testing' }
AXPLPsiUndoCommand class >> isPsi [
	^ true
]
