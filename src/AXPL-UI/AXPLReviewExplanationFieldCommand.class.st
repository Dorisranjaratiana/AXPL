"
Ψ ②: confirm that the explanation of this field is still right after it was
modified. Greyed out when there is nothing to review.
"
Class {
	#name : 'AXPLReviewExplanationFieldCommand',
	#superclass : 'AXPLFieldCommand',
	#category : 'AXPL-UI-Commands',
	#package : 'AXPL-UI',
	#tag : 'Commands'
}

{ #category : 'accessing' }
AXPLReviewExplanationFieldCommand class >> menuOrder [
	^ 42
]

{ #category : 'testing' }
AXPLReviewExplanationFieldCommand >> canBeExecuted [
	^ self isPsiAvailable and: [ (self app psiEngine unreviewedLevelsOf: self field) isNotEmpty ]
]

{ #category : 'executing' }
AXPLReviewExplanationFieldCommand >> execute [
	self app runPsiReviewExplanation: self field label
]

{ #category : 'initialization' }
AXPLReviewExplanationFieldCommand >> initialize [
	super initialize.
	self
		name: 'Marquer comme revu (Ψ)';
		description: 'Ψ ② : confirmer que l''explication reste juste après les modifications.'
]
