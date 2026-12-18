# Retail Transactions: Training Material

*Qingchuan Lu*

``` r
# Same folder layout and file names as the Part 2 automation scripts
data.dir <- "data"
customers.file <- file.path(data.dir, "customers.csv")
products.file <- file.path(data.dir, "products.csv")
transactions.file <- file.path(data.dir, "transactions -- January 2020.csv")
views.file <- file.path(data.dir, "views -- January 2020.csv")

month.start.text <- "2020-01-01"   # the only date a user needs to change
data.tz <- "UTC"                   # every timestamp in the files ends in "Z"
time.format <- "%Y-%m-%dT%H:%M:%OSZ"
valid.time.pattern <- "^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}(\\.\\d+)?Z$"
known.bad.time.pattern <- "(:\\d{2})\\.:00Z$"   # the one malformed format found in the data

first.n.days <- 7
seconds.per.day <- 24 * 60 * 60
top.n <- 3
views.unit <- 10
digits.shown <- 2
```

``` r
round.numerics <- function(x, digits){
  if(is.numeric(x)){
    x <- round(x = x, digits = digits)
  }
  return(x)
}

# Repair the known malformed pattern, parse in UTC, and stop if anything is still unreadable
parse.utc <- function(x){
  if(!is.character(x)){
    x <- format(x, "%Y-%m-%dT%H:%M:%OS6Z", tz = data.tz)
  }
  x <- sub(known.bad.time.pattern, "\\1Z", x)   # "10:04:24.:00Z" -> "10:04:24Z"
  parsed <- as.POSIXct(x, format = time.format, tz = data.tz)
  if(anyNA(parsed)){
    stop(sum(is.na(parsed)), " timestamps could not be parsed")
  }
  return(parsed)
}

# Start and end of a month, derived from the start date alone
month.window <- function(start.text){
  start <- as.POSIXct(start.text, tz = data.tz)
  end <- seq(start, by = "month", length.out = 2)[2]
  return(list(start = start, end = end))
}

# Compact table for the training examples
show.table <- function(dat, caption){
  dat <- dat[, lapply(.SD, round.numerics, digits = digits.shown)]
  knitr::kable(dat, caption = caption, format.args = list(big.mark = ","))
}
```

``` r
str(views)
str(transactions)
views[!grepl(valid.time.pattern, time)]
```

``` r
transactions[, revenue := price * quantity]
```

## Introduction

These materials explain the three data issues involved in our monthly report template (Part 2: `Monthly-Report.Rmd` and `Generate January Report.R` and `Generate February Report.R`). These issues will all lead to incorrect calculation results, and the system will not report any errors. Therefore, it is worth delving deeper into and resolving them. The relevant codes follow the norms we reviewed in Part 3: store numerical values as constants, write repetitive steps as functions, and use `data.table` for all calculations. The `parse.utc()` and `month.window()` functions mentioned below can be directly copied and used in the monthly report template. Thus, all the problems can be solved.

## Challenge 1: Cleaning Timestamp Data

**Why it is difficult.** This issue affects Q1 and any question that filters by date. The time columns look identical, but `fread` reads them differently:

``` r
data.table(file = c("transactions", "views"),
           time_read_as = c(class(transactions$time)[1], class(views$time)[1]))
```

    ##            file time_read_as
    ##          <char>       <char>
    ## 1: transactions      POSIXct
    ## 2:        views    character

``` r
views[!grepl(valid.time.pattern, time)]
```

    ##     customer_id       product_id                     time
    ##          <char>           <char>                   <char>
    ## 1: h55ingI1H6qx dXews9b7K4I1m7XA 2020-01-06T10:04:24.:00Z

One malformed timestamp causes `views$time` to be read as text. If it is parsed without checking, that row becomes `NA` and may be silently removed by later date filters. All timestamps should also be parsed in UTC because the source values end in `Z`.

**Technique.** `parse.utc()` repairs only the known malformed pattern, parses in UTC, and stops the report if any value remains unreadable, so a new kind of error is reported rather than hidden. `month.window()` derives the month end from the start date, so the Part 2 automation script would need only one date instead of two that could be mismatched.

``` r
views[, time := parse.utc(time)]
transactions[, time := parse.utc(time)]

month <- month.window(month.start.text)
first.week.end <- month$start + first.n.days * seconds.per.day
views <- views[time >= month$start & time < month$end]
transactions <- transactions[time >= month$start & time < month$end]

data.table(views_NA_after_cleaning = sum(is.na(views$time)), month_end = month$end)
```

    ##    views_NA_after_cleaning  month_end
    ##                      <int>     <POSc>
    ## 1:                       0 2020-02-01

**Result.** Zero unreadable timestamps, one clock for both files, and one line to change for a new month. The resulting Q1 answer matches the Part 2 January report (shown in Challenge 2).

## Challenge 2: Counting and Joining View Data

**Why it is difficult.** This issue affects Q1, Q2, Q8, and Q9. Each row of `views` is one page load, and customers return to the same product repeatedly. `views` also has no category column, although Q1 and Q2 report by category.

``` r
views[, .N, by = .(customer_id, product_id)][, .(customer_product_pairs = .N,
                                                share_viewed_more_than_once = mean(N > 1))]
```

    ##    customer_product_pairs share_viewed_more_than_once
    ##                     <int>                       <num>
    ## 1:                1297297                   0.7749143

**Technique.** Attach the category once with a left join, then decide whether each question counts page loads (`.N`) or distinct products (`uniqueN()`).

``` r
views.with.category <- merge(views, products[, .(product_id, category)],
                             by = "product_id", all.x = TRUE)

q1.check <- views.with.category[time < first.week.end, .(views = .N), by = .(product_id, category)]
setorder(q1.check, -views, product_id)
show.table(head(q1.check, top.n), "Q1 check: top products in the first 7 days (matches the Part 2 report)")
```

| product_id       | category | views |
|:-----------------|:---------|------:|
| hZmcs0gqq3PNAWCx | shoes    |   237 |
| dMtPVNCmlSXcL6iP | shirt    |   232 |
| OmXDXPBgWZByPuL9 | shoes    |   223 |

Q1 check: top products in the first 7 days (matches the Part 2 report)

``` r
customer.views <- views[, .(total_views = .N, unique_products = uniqueN(product_id)), by = customer_id]
show.table(customer.views[, .(measure = c("total views (.N, Q9)", "unique products (uniqueN, Q8)"),
                              median = c(median(total_views), median(unique_products)))],
           "Two ways to count browsing per customer")
```

| measure                       | median |
|:------------------------------|-------:|
| total views (.N, Q9)          |     28 |
| unique products (uniqueN, Q8) |      8 |

Two ways to count browsing per customer

**Result.** The median customer loaded 28 pages but viewed only 8 distinct products. This shows why the correct counting method must be chosen before answering a business question.

## Challenge 3: Defining the Correct Customer Population

**Why it is difficult.** This issue affects Q4, Q6, Q7, and Q9. Customers, viewers, and buyers are three different groups, and spending does not exist for customers who did not buy. A merge that keeps only matching rows silently answers a different question.

``` r
data.table(all_customers = nrow(customers),
           customers_with_a_view = uniqueN(views$customer_id),
           customers_with_a_purchase = uniqueN(transactions$customer_id))
```

    ##    all_customers customers_with_a_view customers_with_a_purchase
    ##            <int>                 <int>                     <int>
    ## 1:        100000                 67243                     35345

**Technique.** Build one customer-level table from `customers`, left-join each monthly summary, fill missing activity with zero, and filter for each question.

``` r
customer.spending <- transactions[, .(spending = sum(revenue)), by = customer_id]
analysis <- merge(customers, customer.views, by = "customer_id", all.x = TRUE)
analysis <- merge(analysis, customer.spending, by = "customer_id", all.x = TRUE)
analysis[is.na(total_views), `:=`(total_views = 0, unique_products = 0)]
analysis[is.na(spending), spending := 0]
analysis[, `:=`(viewed = total_views > 0, purchased = spending > 0)]

views.coefficient <- function(dat){
  model <- lm(spending ~ I(total_views / views.unit) + age + gender + income + region, data = dat)
  coef(model)[[2]]
}

population.effect <- data.table(
  population = c("buyers only (Q4, Q6)", "viewers, zero spending filled (Q7, Q9)"),
  customers = c(analysis[purchased == TRUE, .N], analysis[viewed == TRUE, .N]),
  mean_spending = c(analysis[purchased == TRUE, mean(spending)], analysis[viewed == TRUE, mean(spending)]),
  spending_per_10_views = c(views.coefficient(analysis[purchased == TRUE]),
                            views.coefficient(analysis[viewed == TRUE])))
show.table(population.effect, "Same data, different populations, different answers")
```

| population                             | customers | mean_spending | spending_per_10_views |
|:---------------------------------------|----------:|--------------:|----------------------:|
| buyers only (Q4, Q6)                   |    35,345 |        495.91 |                 38.19 |
| viewers, zero spending filled (Q7, Q9) |    67,243 |        260.67 |                 39.27 |

Same data, different populations, different answers

**Result.** In the purchasing group, the average spending amount is \$495.91; however, in the browsing group that includes zero spending records, this figure is \$260.67. The former is consistent with the data from Q4, while the model coefficient of the latter is in line with Q9 in “Part Two: January Report”. This confirms that the definitions of both groups are accurate. Since each customer corresponds to only one row of data, selecting the group becomes an intuitive filtering operation rather than an incidental result in the data merging process.

## Instructions for new consultants

1.  Please place the four CSV files in the `data` folder to meet the requirements of the “Part 2” automation script. If a new month arrives, only the file names and the `month.start.text` parameter need to be changed.
2.  Please make sure to use the `parse.utc()` function to parse the time. If the program is interrupted due to an error, first check the rows that failed the `valid.time.pattern` verification, and then make any modifications.
3.  Before calculating the page views, it is necessary to clarify whether the indicator meaning refers to the number of page loads (`.N`) or the number of unique products (`uniqueN`); in addition, the `products` table can be associated and merged with the `category` information.
4.  Before performing the mean calculation or regression analysis, please first define the population, and then filter the `analysis` table based on this. For customers who did not make a purchase, their spending amount should be recorded as 0 instead of a missing value.
