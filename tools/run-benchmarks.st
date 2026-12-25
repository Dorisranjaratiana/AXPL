"Lance les mesures AXΨL (paquet AXPL-Benchmarks) dans une image où AXPL est
chargé, écrit le rapport dans axpl-mesures.md à côté de l'image et l'affiche :
  ./pharo --headless AXPL.image st --quit chemin/vers/tools/run-benchmarks.st"
| report file |
report := AXPLBenchmark new report.
file := FileLocator imageDirectory asFileReference / 'axpl-mesures.md'.
file ensureDelete.
file writeStreamDo: [ :stream | stream nextPutAll: report ].
Stdio stdout nextPutAll: report; lf; nextPutAll: 'Rapport écrit dans ' , file fullName; lf; flush.
