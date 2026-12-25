Extension { #name : 'SRPasswordDescription' }

{ #category : '*AXPL-Descriptions' }
SRPasswordDescription >> acceptAXPLVisitor: aVisitor [
	"Without this method, SRPasswordDescription would inherit the dispatch of
	SRStringDescription: the password would be shown in clear on the desktop
	and returned in clear in the web JSON."
	^ aVisitor visitPasswordDescription: self
]
