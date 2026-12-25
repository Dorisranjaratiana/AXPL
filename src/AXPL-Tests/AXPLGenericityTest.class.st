"
Genericity and validation tests of the framework: the same AXPLFormBuilder
works with any business object implementing descriptionForAXPL (ClientHopital
and Etudiant), the field order declared through priority: is preserved by the
real SRPriorityContainer, and the validation conditions (beRequired,
bePositive, addCondition:labelled:) are respected.
"
Class {
	#name : 'AXPLGenericityTest',
	#superclass : 'TestCase',
	#instVars : [
		'client',
		'container',
		'builder'
	],
	#category : 'AXPL-Tests',
	#package : 'AXPL-Tests'
}

{ #category : 'running' }
AXPLGenericityTest >> setUp [
    super setUp.
    client := ClientHopital new.
    container := client class descriptionForAXPL.
    builder := AXPLFormBuilder new
        targetObject: client;
        metaContainer: container;
        yourself.
]

{ #category : 'tests' }
AXPLGenericityTest >> testGenericite [
    "The framework works with any object implementing descriptionForAXPL"
    self assert: (client class respondsTo: #descriptionForAXPL).
    self assert: container children notEmpty.
    self assert: (builder build isKindOf: Collection).
]

{ #category : 'tests' }
AXPLGenericityTest >> testGenericiteEtudiant [
    "The framework also works with Etudiant, not only ClientHopital"
    | etudiant etudiantContainer etudiantBuilder |
    etudiant := Etudiant new.
    etudiantContainer := etudiant class descriptionForAXPL.
    etudiantBuilder := AXPLFormBuilder new
        targetObject: etudiant;
        metaContainer: etudiantContainer;
        userLevel: #simple;
        yourself.
    self assert: etudiantContainer children notEmpty.
    self assert: (etudiantBuilder build allSatisfy: [ :d | d level = #simple ]).
    self assert: etudiantContainer children first label equals: 'Nom'.
]

{ #category : 'tests' }
AXPLGenericityTest >> testOrdreChampsParPriorite [
    "The real SRPriorityContainer sorts its children by priority:: checks that the
    complete declared order (not only the first) is preserved after migrating to
    SimpleRene's real container."
    | labels |
    labels := container children collect: [ :d | d label ].
    self assert: labels asArray equals: #(
        'Nom' 'Prénom' 'Âge' 'Sexe' 'Urgent' 'Allergies' 'Diagnostic'
        'Traitement' 'Antécédents' 'Médecin Référent' 'Date d''Admission'
        'N° Chambre' 'Téléphone' 'Contact d''Urgence' 'Assurance' 'Statut de Sortie').
]

{ #category : 'tests' }
AXPLGenericityTest >> testOrdreChampsParPrioriteEtudiant [
    "Same check as testOrdreChampsParPriorite, on the Etudiant side: coverage parity
    between the two demonstration business objects."
    | etudiant labels |
    etudiant := Etudiant new.
    labels := etudiant class descriptionForAXPL children collect: [ :d | d label ].
    self assert: labels asArray equals: #(
        'Nom' 'Prénom' 'Matricule' 'Filière' 'Moyenne' 'Date Naissance'
        'E-mail' 'Boursier' 'Montant Bourse' 'Remarques' 'Éligible Diplôme' 'Adresse').
]

{ #category : 'tests' }
AXPLGenericityTest >> testValidationAgePositif [
    "beRequired + bePositive on 'Âge' (ClientHopital)"
    | desc |
    desc := container children detect: [ :d | d label = 'Âge' ].
    self deny: (desc isSatisfiedBy: -5).
    self assert: (desc isSatisfiedBy: 42).
]

{ #category : 'tests' }
AXPLGenericityTest >> testValidationChampRequis [
    "beRequired on 'Nom' (ClientHopital): refuses nil, accepts a String"
    | desc |
    desc := container children detect: [ :d | d label = 'Nom' ].
    self deny: (desc isSatisfiedBy: nil).
    self assert: (desc isSatisfiedBy: 'Doris').
]

{ #category : 'tests' }
AXPLGenericityTest >> testValidationMoyenneEtudiant [
    "Custom condition on 'Moyenne' (Etudiant): bounded between 0 and 20"
    | etudiant etudiantContainer desc |
    etudiant := Etudiant new.
    etudiantContainer := etudiant class descriptionForAXPL.
    desc := etudiantContainer children detect: [ :d | d label = 'Moyenne' ].
    self deny: (desc isSatisfiedBy: 25).
    self assert: (desc isSatisfiedBy: 15).
]
