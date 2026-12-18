# Part 2 - Automation

Part 2 contains one reusable RMarkdown template, two month-specific automation scripts, and the generated January and February HTML reports.

## Files

- `Monthly-Report.Rmd`: reusable reporting template with Q1-Q10
- `Generate January Report.R`: January parameters and rendering script
- `Generate February Report.R`: February parameters and rendering script
- `reports/January 2020/January 2020 Report.html`: January report
- `reports/February 2020/February 2020 Report.html`: February report

## R requirements

Install the required packages once:

```r
install.packages(c("rmarkdown", "data.table", "DT", "knitr"))
```

## Generate the reports

From the repository root, run:

```r
source("part2/Generate January Report.R")
source("part2/Generate February Report.R")
```

Each script locates the shared `data/` directory, creates its month-specific output folder under `part2/reports/`, and renders the same `Monthly-Report.Rmd` template with the appropriate parameters.
