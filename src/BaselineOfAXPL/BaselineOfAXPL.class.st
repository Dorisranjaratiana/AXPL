"
A baseline defines the project's packages, their dependencies on each other and on external projects, and the independent subgroups that can be loaded.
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
        "External dependency: AXPL extends the real SimpleRene framework instead
        of reimplementing a simplified version of it.
        Pinned to a precise commit (rather than the moving master branch)
        so that the build is reproducible."
        spec
            baseline: 'SimpleRene'
            with: [
                spec
                    repository: 'github://pharo-contributions/SimpleRene:de059fc2e3732594fc6e0320e25c966b58a7ba64/src';
                    loads: #( Core ) ].

        "Spec-Form (pharo-spec/Spec-Form, E. Lorenzano): a Spec2 form generator
        built on SimpleRene. Loaded as a PACKAGE, from its repository and
        pinned to a commit, rather than through its baseline: that baseline
        asks for SimpleRene without a version, which would replace the version
        pinned above. It draws the forms of the AXPLFormApp window
        (through AXPL-SpecForm)."
        spec
            package: 'Spec-Form'
            with: [
                spec
                    repository: 'github://pharo-spec/Spec-Form:e05db156ea52b1f49e4b0189126488c3bad797a7/src';
                    requires: #('SimpleRene') ].

        "Project packages in dependency order.
        AXPL-UI (Spec2, the AXPLFormApp window drawn by Spec-Form) and
        AXPL-Json (JSON export) are two concrete implementations of
        AXPLVisitor, each depending only on AXPL-Core, never on the other.
        AXPL-Examples (ClientHopital, Etudiant) is kept apart from the
        framework: these are demonstration business objects; the framework
        never depends on them, it is the other way round (AXPL-Examples only
        requires AXPL-Descriptions).
        AXPL-Scenarios (executable reflexive scenario) uses both the framework
        AND the examples, so it sits apart, above both.
        AXPL-Benchmarks (measurements on generated forms) sits above the
        window, which it measures too."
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

        "A plain `load` loads #default = #core: the whole project."
        spec
            group: 'core' with: #('AXPL-SpecForm' 'AXPL-UI' 'AXPL-Json' 'AXPL-Examples' 'AXPL-Scenarios' 'AXPL-Benchmarks' 'AXPL-Tests' 'AXPL-SpecForm-Tests');
            group: 'default' with: #('core') ]
]
