# Extract Node List from a ranger Forest

Extracts node-level attributes from the trees of a `ranger` random
forest via
[`ranger::treeInfo()`](http://imbs-hl.github.io/ranger/reference/treeInfo.md).
The columns match
[`nodelist.randomForest`](https://jessebrandtdata.github.io/networkformat/reference/nodelist.randomForest.md).
Node IDs match the `from`/`to` values produced by
[`edgelist.ranger`](https://jessebrandtdata.github.io/networkformat/reference/edgelist.ranger.md).
A single-leaf tree (no split) contributes its one leaf row.

## Usage

``` r
# S3 method for class 'ranger'
nodelist(input_object, treenum = NULL, ...)
```

## Arguments

- input_object:

  A `ranger` object fitted with `write.forest = TRUE` (the default)

- treenum:

  Integer vector of tree numbers to extract (default: `NULL` extracts
  all trees). Values must be between 1 and `input_object$num.trees`.

- ...:

  Additional arguments (currently unused)

## Value

A data.frame with one row per node (across all trees) and the following
columns:

- name:

  Node ID within the tree (ranger's 0-based `nodeID`; matches edgelist
  from/to)

- is_leaf:

  Logical: `TRUE` for terminal nodes

- split_var:

  Index of the split variable in
  `input_object$forest$independent.variable.names` (`NA` for leaves)

- split_var_name:

  Name of the split variable (`NA` for leaves)

- split_point:

  Split threshold, the double ranger stores at full precision (`NA` for
  leaves and for unordered factor partition splits). For factor and
  character predictors it is a position in
  `input_object$forest$covariate.levels[[<variable>]]`; see
  [`edgelist.ranger`](https://jessebrandtdata.github.io/networkformat/reference/edgelist.ranger.md)

- prediction:

  Leaf prediction: the class label for classification, the most probable
  class for probability forests, the numeric value for regression (`NA`
  for internal nodes and for survival forests)

- treenum:

  Integer identifying which tree the node belongs to

- label:

  Display label: `"<var>\n<= <threshold>"` for numeric and logical
  splits, the variable name for splits on factor and character
  predictors (the edge labels name the levels), the prediction for
  leaves

- prob\_\*:

  (probability forests only) Class probability at each leaf, one column
  per class, named `"prob_"` followed by the class label as it appears
  in [`levels()`](https://rdrr.io/r/base/levels.html) of the response
  (`"prob_a b"` for class `"a b"`; select such columns with `[[`).
  `prediction` is the class with the highest probability, the first
  column on ties

## Examples

``` r
if (requireNamespace("ranger", quietly = TRUE)) {
  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 3,
                       max.depth = 3)
  head(nodelist(rg))

  # Extract a single tree
  nodelist(rg, treenum = 1)
}
#>   name is_leaf split_var split_var_name split_point prediction treenum
#> 1    0   FALSE         4    Petal.Width        0.75       <NA>       1
#> 2    1    TRUE        NA           <NA>          NA     setosa       1
#> 3    2   FALSE         4    Petal.Width        1.65       <NA>       1
#> 4    3   FALSE         3   Petal.Length        4.95       <NA>       1
#> 5    4   FALSE         4    Petal.Width        1.85       <NA>       1
#> 6    5    TRUE        NA           <NA>          NA versicolor       1
#> 7    6    TRUE        NA           <NA>          NA  virginica       1
#> 8    7    TRUE        NA           <NA>          NA  virginica       1
#> 9    8    TRUE        NA           <NA>          NA  virginica       1
#>                   label
#> 1  Petal.Width\n<= 0.75
#> 2                setosa
#> 3  Petal.Width\n<= 1.65
#> 4 Petal.Length\n<= 4.95
#> 5  Petal.Width\n<= 1.85
#> 6            versicolor
#> 7             virginica
#> 8             virginica
#> 9             virginica
```
