# Changelog

## networkformat (development version)

### Bug fixes

- [`nodelist()`](https://jessebrandtdata.github.io/networkformat/reference/nodelist.md)
  on a `randomForest` labels numeric splits `"<var>\n<= <threshold>"`
  instead of `"<var>\n< <threshold>"`. randomForest sends a value equal
  to the split point to the left daughter, so the old label put ties on
  the wrong side. `split_point` and the edgelist’s `direction` were
  already correct.

### Features

- `ranger` forests are supported:
  [`edgelist()`](https://jessebrandtdata.github.io/networkformat/reference/edgelist.md),
  [`nodelist()`](https://jessebrandtdata.github.io/networkformat/reference/nodelist.md),
  [`as.igraph()`](https://jessebrandtdata.github.io/networkformat/reference/as.igraph.md)
  and
  [`as_tbl_graph()`](https://jessebrandtdata.github.io/networkformat/reference/as_tbl_graph.md)
  methods with the same `treenum` argument, output columns and
  `"<treenum>.<node>"` vertex naming as the `randomForest` methods. Node
  IDs are ranger’s 0-based `nodeID`. Predictions keep ranger’s value
  (class label or number); probability forests predict the most probable
  class and add `prob_<class>` node columns named with the class labels
  as they are (`prob_a b` for class `"a b"`). `split_point` is the
  threshold ranger stores, at full precision. The edgelist adds a
  `label` column with the split rule, which carries unordered-factor
  partition splits verbatim
  ([\#18](https://github.com/jessebrandtdata/networkformat/issues/18))
  and names the levels taking each edge for threshold splits on factor
  and character predictors (`"f in b, d"`), in the level order ranger
  splits on (`forest$covariate.levels`, which
  `respect.unordered.factors = "order"` reorders); `split_point` keeps
  ranger’s threshold on those level positions, and the nodelist labels
  those split nodes with the variable name. A single-leaf tree (no
  split) adds no edges, one leaf row to the nodelist and one isolated
  vertex to the graph.

## networkformat 0.1.2

CRAN release: 2026-10-16

### CRAN resubmission

- Reworded the `DESCRIPTION` Description field so it no longer opens by
  restating the package title, and put ‘tidyselect’ in single quotes
  alongside the other software names, per CRAN review feedback on 0.1.1.
- No user-facing changes to code, documentation or behaviour.

## networkformat 0.1.1

### Features

- [`edgelist()`](https://jessebrandtdata.github.io/networkformat/reference/edgelist.md)
  generic with methods for:
  - Atomic vectors — sequential edges connecting element `i` to `i + 1`
  - `data.frame` — column-pair edges with tidyselect, `na.rm`,
    `symmetric_cols`, `dedupe`, and `weights`
  - `randomForest` — parent-child splits with `treenum` filtering
  - `tree` — parent-child splits with parsed split components
  - `rpart` — parent-child splits with parsed split components
  - `xgb.Booster` — parent-child splits with feature/split/quality/cover
  - `gbm` — parent-child splits with `treenum` filtering
- [`nodelist()`](https://jessebrandtdata.github.io/networkformat/reference/nodelist.md)
  generic with methods for:
  - Atomic vectors — unique values with frequency counts
  - `data.frame` — reorder with `id_col` first
  - `randomForest` — node attributes per tree
  - `tree` — node attributes with labels
  - `rpart` — node attributes with labels
  - `xgb.Booster` — node attributes with labels
  - `gbm` — node attributes per tree
- [`as.igraph()`](https://jessebrandtdata.github.io/networkformat/reference/as.igraph.md)
  methods for one-step igraph construction from `tree`, `randomForest`,
  `rpart`, `xgb.Booster`, and `gbm` models — registered against igraph’s
  [`as.igraph()`](https://jessebrandtdata.github.io/networkformat/reference/as.igraph.md)
  generic via delayed S3 registration
- [`as_tbl_graph()`](https://jessebrandtdata.github.io/networkformat/reference/as_tbl_graph.md)
  methods for one-step tbl_graph construction from the same model types
  — registered against tidygraph’s
  [`as_tbl_graph()`](https://jessebrandtdata.github.io/networkformat/reference/as_tbl_graph.md)
  generic via delayed S3 registration
- `weights` parameter for `edgelist.data.frame` and vector method —
  collapses duplicate rows and adds a `weight` count column
- Bundled `courses` dataset for examples
- 3 vignettes: package introduction, edgelist/nodelist guide,
  visualization
- Comprehensive test suite (275+ tests)
