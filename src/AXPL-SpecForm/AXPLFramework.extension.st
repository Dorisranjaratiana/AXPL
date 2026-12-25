Extension { #name : 'AXPLFramework' }

{ #category : '*AXPL-SpecForm' }
AXPLFramework >> specFormPresenterAt: aLevel [
	"The form of this level, drawn by Spec-Form (instead of AXPLSpecVisitor)."
	^ AXPLSpecFormPresenter on: self level: aLevel
]
