"
Une baseline définit les packages du projet, leurs dépendances mutuelles et vis-à-vis des projets externes, ainsi que les sous-groupes indépendants pouvant être chargés.
"
Class {
	#name : 'BaselineOfAXPL',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfAXPL',
	#package : 'BaselineOfAXPL'
}

{ #category : 'baselines' }
BaselineOfAXPL >> baseline: spec [
    <baseline>
    spec for: #common do: [
        "Dépendance externe : AXPL étend le vrai framework SimpleRene au lieu
        d'en réimplémenter une version simplifiée.
        Épinglé sur un commit précis (plutôt que la branche master mobile)
        pour la reproductibilité du build."
        spec
            baseline: 'SimpleRene'
            with: [
                spec
                    repository: 'github://pharo-contributions/SimpleRene:de059fc2e3732594fc6e0320e25c966b58a7ba64/src';
                    loads: #( Core ) ].

        "Spec-Form (pharo-spec/Spec-Form, E. Lorenzano) : générateur de
        formulaires Spec2 construit sur SimpleRene. Chargé comme PACKAGE, depuis son dépôt et
        épinglé sur un commit, plutôt que par sa baseline : celle-ci
        demande SimpleRene sans version, ce qui remplacerait la version
        épinglée ci-dessus. C'est lui qui dessine les formulaires de la
        fenêtre AXPLFormApp (via AXPL-SpecForm)."
        spec
            package: 'Spec-Form'
            with: [
                spec
                    repository: 'github://pharo-spec/Spec-Form:e05db156ea52b1f49e4b0189126488c3bad797a7/src';
                    requires: #('SimpleRene') ].

        "Packages du projet dans l'ordre de dépendance.
        AXPL-UI (Spec2, la fenêtre AXPLFormApp dessinée par Spec-Form) et
        AXPL-Json (export JSON) sont deux implémentations concrètes
        d'AXPLVisitor, chacune ne dépendant que d'AXPL-Core — jamais l'une
        de l'autre.
        AXPL-Examples (ClientHopital, Etudiant) est séparé du framework :
        ce sont des objets métier de démonstration ; le framework ne dépend
        jamais d'eux, c'est l'inverse (AXPL-Examples ne requiert
        qu'AXPL-Descriptions).
        AXPL-Scenarios (scénario réflexif exécutable) utilise le framework
        ET les exemples : il est donc à part, au-dessus des deux.
        AXPL-Benchmarks (mesures sur des formulaires générés) est au-dessus
        de la fenêtre, qu'elle mesure aussi."
        spec
            package: 'AXPL-Descriptions' with: [ spec requires: #('SimpleRene') ];
            package: 'AXPL-Core' with: [ spec requires: #('AXPL-Descriptions') ];
            package: 'AXPL-Examples' with: [ spec requires: #('AXPL-Descriptions') ];
            package: 'AXPL-SpecForm' with: [ spec requires: #('AXPL-Core' 'Spec-Form') ];
            package: 'AXPL-UI' with: [ spec requires: #('AXPL-Core' 'AXPL-SpecForm') ];
            package: 'AXPL-Json' with: [ spec requires: #('AXPL-Core') ];
            package: 'AXPL-Scenarios' with: [ spec requires: #('AXPL-UI' 'AXPL-Examples') ];
            package: 'AXPL-Benchmarks' with: [ spec requires: #('AXPL-Core' 'AXPL-UI') ];
            package: 'AXPL-Tests' with: [ spec requires: #('AXPL-Core' 'AXPL-UI' 'AXPL-Json' 'AXPL-Examples' 'AXPL-Scenarios' 'AXPL-Benchmarks') ];
            package: 'AXPL-SpecForm-Tests' with: [ spec requires: #('AXPL-SpecForm' 'AXPL-Examples') ].

        "Un simple `load` charge #default = #core : tout le projet."
        spec
            group: 'core' with: #('AXPL-SpecForm' 'AXPL-UI' 'AXPL-Json' 'AXPL-Examples' 'AXPL-Scenarios' 'AXPL-Benchmarks' 'AXPL-Tests' 'AXPL-SpecForm-Tests');
            group: 'default' with: #('core') ]
]
