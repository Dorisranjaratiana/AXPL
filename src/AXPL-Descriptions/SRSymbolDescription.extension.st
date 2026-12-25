Extension { #name : 'SRSymbolDescription' }

{ #category : '*AXPL-Descriptions' }
SRSymbolDescription >> acceptAXPLVisitor: aVisitor [
	"It would otherwise inherit the dispatch of SRStringDescription: a text
	field whose input (a String) would always be refused by the type check
	(Symbol), hence never saved, with no visible error. An explicit refusal
	is better than a field that does not work."
	^ aVisitor visitDescription: self
]
