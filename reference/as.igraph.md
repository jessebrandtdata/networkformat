# Convert to igraph

S3 methods for converting tree-based model objects into
[`igraph`](https://r.igraph.org/reference/aaa-igraph-package.html) graph
objects. Each method calls
[`edgelist`](https://jessebrandtdata.github.io/networkformat/reference/edgelist.md)
and
[`nodelist`](https://jessebrandtdata.github.io/networkformat/reference/nodelist.md)
internally and handles column reconciliation so you get a ready-to-use
graph. These methods are registered against the
[`as.igraph`](https://r.igraph.org/reference/as.igraph.html) generic
from igraph via delayed S3 registration and are available whenever
igraph is loaded.

## Usage

``` r
# S3 method for class 'tree'
as.igraph(x, ...)

# S3 method for class 'randomForest'
as.igraph(x, treenum = NULL, ...)

# S3 method for class 'ranger'
as.igraph(x, treenum = NULL, ...)

# S3 method for class 'rpart'
as.igraph(x, ...)

# S3 method for class 'xgb.Booster'
as.igraph(x, treenum = NULL, ...)

# S3 method for class 'gbm'
as.igraph(x, treenum = NULL, ...)
```

## Arguments

- x:

  An object to convert (`tree`, `randomForest`, `ranger`, `rpart`,
  `xgb.Booster`, or `gbm`).

- ...:

  Additional arguments passed to methods.

- treenum:

  Integer vector of tree numbers to extract. Default `NULL` returns all
  trees combined into one graph with disconnected components. Pass a
  single integer (e.g. `1`) to extract one tree.

## Value

An [`igraph`](https://r.igraph.org/reference/aaa-igraph-package.html)
object. For `randomForest` and `ranger` with multiple trees, the graph
contains disconnected components (one per tree), vertices named
`"<treenum>.<node>"`, and a `treenum` vertex/edge attribute. A
single-leaf tree (no split) is one isolated vertex.

## Examples

``` r
if (requireNamespace("rpart", quietly = TRUE) &&
    requireNamespace("igraph", quietly = TRUE)) {
  fit <- rpart::rpart(Sepal.Length ~ ., data = iris)
  g <- igraph::as.igraph(fit)
  igraph::vcount(g)
  igraph::ecount(g)
}
#> [1] 12
```
