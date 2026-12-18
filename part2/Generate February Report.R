# ============================================================
# ZYA Sales Monthly Report Automation
#
# To generate a report for another month, update the settings
# in the section below. Do not modify the reporting template.
# ============================================================


# 1. REPORT SETTINGS -----------------------------------------

# Locate this script, the project folder, and the shared data folder.
# Run the complete file with source(); it does not depend on the current
# working directory.
script.file <- normalizePath(sys.frame(1)$ofile)
part2.dir <- dirname(script.file)
project.dir <- dirname(part2.dir)
data.dir <- file.path(project.dir, "data")

report.month <- "February 2020"

month.start <- "2020-02-01"
month.end <- "2020-03-01"

customers.file <- file.path(data.dir, "customers.csv")
products.file <- file.path(data.dir, "products.csv")

transactions.file <- file.path(
  data.dir,
  "transactions -- February 2020.csv"
)

views.file <- file.path(
  data.dir,
  "views -- February 2020.csv"
)


# 2. OUTPUT SETTINGS -----------------------------------------

output.folder <- file.path(
  part2.dir,
  "reports",
  report.month
)

output.file <- paste0(
  report.month,
  " Report.html"
)

dir.create(
  output.folder,
  recursive = TRUE,
  showWarnings = FALSE
)


# 3. GENERATE REPORT -----------------------------------------

rmarkdown::render(
  input = file.path(part2.dir, "Monthly-Report.Rmd"),

  params = list(
    report_month = report.month,
    month_start = month.start,
    month_end = month.end,
    customers_file = customers.file,
    products_file = products.file,
    transactions_file = transactions.file,
    views_file = views.file
  ),

  output_file = output.file,
  output_dir = output.folder,

  envir = new.env()
)
