"Runs the AXΨL measurements (AXPL-Benchmarks package) in an image where AXPL is
loaded, writes the report into axpl-mesures.md next to the image and displays it:
  ./pharo --headless AXPL.image st --quit path/to/tools/run-benchmarks.st"
| report file |
report := AXPLBenchmark new report.
file := FileLocator imageDirectory asFileReference / 'axpl-mesures.md'.
file ensureDelete.
file writeStreamDo: [ :stream | stream nextPutAll: report ].
Stdio stdout nextPutAll: report; lf; nextPutAll: 'Rapport écrit dans ' , file fullName; lf; flush.
