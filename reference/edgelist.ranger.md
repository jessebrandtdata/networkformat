# Extract Edgelist from a ranger Forest

Converts a `ranger` random forest into a network edgelist by extracting
parent-child relationships from one or more trees via
[`ranger::treeInfo()`](http://imbs-hl.github.io/ranger/reference/treeInfo.md).
The columns match
[`edgelist.randomForest`](https://jessebrandtdata.github.io/networkformat/reference/edgelist.randomForest.md),
plus a `label` column with the split rule, so code written for one
engine works with the other.

## Usage

``` r
# S3 method for class 'ranger'
edgelist(input_object, treenum = NULL, ...)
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

A data.frame with the following columns:

- from:

  Parent node ID within the tree (0-based)

- to:

  Child node ID (left or right child)

- split_var:

  Index of the split variable in
  `input_object$forest$independent.variable.names`

- split_point:

  Split threshold, the double ranger stores (at full precision): values
  `<=` go left. For factor and character predictors it is a position in
  `input_object$forest$covariate.levels[[<variable>]]` (levels at
  positions `<=` it go left; `label` names them). `NA` for unordered
  factor partition splits

- prediction:

  Prediction at the child node (`NA` for internal children): the class
  label for classification, the most probable class for probability
  forests, the numeric value for regression

- direction:

  Branch direction: `"left"` or `"right"`

- treenum:

  Tree number within the forest

- split_var_name:

  Name of the split variable

- label:

  Split rule for the edge, e.g. `"Petal.Width <= 0.8"`, or for a factor
  threshold split the levels taking the edge, e.g. `"f in b, d"`

## Details

Node IDs are ranger's own 0-based `nodeID` values (the root is `0`), the
same IDs `predict(type = "terminalNodes")` returns.

A tree that is a single leaf (no split, common in imbalanced
classification and for a constant response) contributes no rows. When
every requested tree is a single leaf the result is a zero-row
data.frame with the usual columns.

Unordered factor splits grown with
`respect.unordered.factors = "partition"` have no numeric threshold:
`split_point` is `NA` and `label` carries ranger's `splitval` string
verbatim, a comma-separated list of the factor level positions (in the
original level order) sent to the right child. The right edge reads
`"<var> in <levels>"` and the left edge `"<var> not in <levels>"`.

Every other split on a factor or character predictor (ordered factors,
and unordered factors grown with `respect.unordered.factors = "ignore"`
or `"order"`) is a threshold on level positions in
`input_object$forest$covariate.levels[[<variable>]]`, which in `"order"`
mode is ranger's own reordering of the levels, not
[`levels()`](https://rdrr.io/r/base/levels.html) of the data.
`split_point` keeps ranger's threshold on those positions, and `label`
names the levels that take each edge, comma-separated in
`covariate.levels` order: `"<var> in b, d"` on the left edge and
`"<var> in e, c, a"` on the right. Numeric and logical predictors are
labelled `"<var> <= <threshold>"` and `"<var> > <threshold>"`.

## Examples

``` r
if (requireNamespace("ranger", quietly = TRUE)) {
  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 5,
                       max.depth = 3)

  # Extract all trees
  head(edgelist(rg))

  # Extract specific trees
  edgelist(rg, treenum = c(1, 3))
}
#>    from to split_var split_point prediction direction treenum split_var_name
#> 1     0  1         4        0.75     setosa      left       1    Petal.Width
#> 2     2  3         4        1.65       <NA>      left       1    Petal.Width
#> 3     3  5         3        4.95 versicolor      left       1   Petal.Length
#> 4     4  7         4        1.85  virginica      left       1    Petal.Width
#> 5     0  2         4        0.75       <NA>     right       1    Petal.Width
#> 6     2  4         4        1.65       <NA>     right       1    Petal.Width
#> 7     3  6         3        4.95  virginica     right       1   Petal.Length
#> 8     4  8         4        1.85  virginica     right       1    Petal.Width
#> 9     0  1         1        5.45       <NA>      left       3   Sepal.Length
#> 10    1  3         3        2.70     setosa      left       3   Petal.Length
#> 11    2  5         4        1.75       <NA>      left       3    Petal.Width
#> 12    5  7         3        2.60     setosa      left       3   Petal.Length
#> 13    0  2         1        5.45       <NA>     right       3   Sepal.Length
#> 14    1  4         3        2.70 versicolor     right       3   Petal.Length
#> 15    2  6         4        1.75  virginica     right       3    Petal.Width
#> 16    5  8         3        2.60 versicolor     right       3   Petal.Length
#>                   label
#> 1   Petal.Width <= 0.75
#> 2   Petal.Width <= 1.65
#> 3  Petal.Length <= 4.95
#> 4   Petal.Width <= 1.85
#> 5    Petal.Width > 0.75
#> 6    Petal.Width > 1.65
#> 7   Petal.Length > 4.95
#> 8    Petal.Width > 1.85
#> 9  Sepal.Length <= 5.45
#> 10  Petal.Length <= 2.7
#> 11  Petal.Width <= 1.75
#> 12  Petal.Length <= 2.6
#> 13  Sepal.Length > 5.45
#> 14   Petal.Length > 2.7
#> 15   Petal.Width > 1.75
#> 16   Petal.Length > 2.6
```
