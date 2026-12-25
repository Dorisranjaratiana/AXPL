"Loads AXΨL into the current image and saves it.
Used by the CI (.github/workflows/tests.yml, image job):
  ./pharo AXPL.image st --quit tools/build-image.st
The AXPL_REPO environment variable gives the repository folder."
| repo |
repo := Smalltalk os environment at: 'AXPL_REPO'.
[ Metacello new
    baseline: 'AXPL';
    repository: 'tonel://' , repo , '/src';
    onConflict: [ :ex | ex useIncoming ];
    onUpgrade: [ :ex | ex useIncoming ];
    load ] on: Warning do: [ :w | w resume ].
Stdio stdout nextPutAll: 'AXΨL chargé'; lf; flush.
Smalltalk snapshot: true andQuit: true.
