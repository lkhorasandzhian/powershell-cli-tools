# PowerShell CLI Tools · v2.1.0 benchmarks

The reports compare v2.1.0 with v2.0.1 across 72 scenarios for `Get-FileCount`, `Get-LineCount` and `Get-CodeStats`. The largest project contains 500,000 files and 50 million lines.

| File | Contents |
| --- | --- |
| [report.pdf](report.pdf) | English report with the test setup, findings and detailed results. |
| [report.ru.pdf](report.ru.pdf) | Полный отчёт на русском языке с методикой и результатами всех тестов. |
| [results.csv](results.csv) | One row per scenario with both versions’ counts, warm-up times, five timed runs, medians, peak memory and correctness checks. |
| [charts/execution-time.svg](charts/execution-time.svg) | Median run time in seconds for each command and version. |
| [charts/memory-usage.svg](charts/memory-usage.svg) | Peak memory of the PowerShell process in MiB, including warm-up. |
| [charts/speedup.svg](charts/speedup.svg) | Median time in v2.0.1 divided by median time in v2.1.0. |

The charts show all 20 extensions (`-Exts *`) across six project sizes. The reports and CSV also cover narrower filters, long files and directory exclusions.

Only 63 scenarios produced identical output. On Linux, v2.0.1 included files from `node_modules`, `bin` and `obj` in the nine exclusion tests. The CSV leaves speedup and memory change blank for those rows because the workloads differed.
