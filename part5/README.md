# Part 5 - Training Material

Training material for new consultants on three data issues in the monthly report template:

1. Cleaning timestamp data
2. Counting and joining view data
3. Defining the correct customer population

## Files

- [`Training-Materials.Rmd`](Training-Materials.Rmd): the R Markdown source
- [`Training-Materials.md`](Training-Materials.md): the same content in a format that GitHub displays directly
- [`Training-Materials.html`](Training-Materials.html): the original knitted report; download it and open it in a browser

The examples use the January 2020 CSV files described in [`data/README.md`](../data/README.md).

To knit the source, run this from the repository root so that the `data/` path resolves:

```r
rmarkdown::render("part5/Training-Materials.Rmd", knit_root_dir = getwd())
```
