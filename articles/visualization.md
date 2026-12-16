# Visualizing models as networks

Tree-based models — decision trees, random forests, boosted ensembles —
are networks: nodes connected by edges. **networkformat** converts them
into graph objects so you can draw them with
[ggraph](https://ggraph.data-imaginist.com/) like any other network.

``` r

library(networkformat)
library(ggraph)
library(tidygraph)
```

## From model to plot

Fit a model, convert it, plot it:

``` r

tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)

as_tbl_graph(tr) |>
  ggraph(layout = "tree") +
  geom_edge_diagonal(colour = "grey60") +
  geom_node_label(aes(label = label, fill = is_leaf), size = 3) +
  scale_fill_brewer(palette = "Set2", name = "Terminal node") +
  theme_graph(base_family = "sans")
```

![](visualization_files/figure-html/tree-minimal-1.png)

[`as_tbl_graph()`](https://jessebrandtdata.github.io/networkformat/reference/as_tbl_graph.md)
returns a tidygraph `tbl_graph`, which is what
[`ggraph()`](https://ggraph.data-imaginist.com/reference/ggraph.html)
plots. Every node arrives with attributes ready to map — `label` (a
display label the package builds for you), `var` (the split variable),
`yval` (the prediction), `is_leaf`, `n` (observations reaching the
node), and `depth`. Edges carry the parsed split rule: `split_var`,
`split_op`, and `split_point`.

If you prefer igraph, `as.igraph(tr)` returns an igraph object with the
same attributes.

## Under the hood: edgelists and nodelists

[`as_tbl_graph()`](https://jessebrandtdata.github.io/networkformat/reference/as_tbl_graph.md)
is a convenience wrapper. The package’s core functions return plain data
frames you can inspect, filter, or join before building a graph:

``` r

edges <- edgelist(tr)
nodes <- nodelist(tr)
head(edges, 3)
#>   from to              label    split_var split_op split_point
#> 1    1  2 Sepal.Length <5.55 Sepal.Length        <        5.55
#> 2    2  4   Sepal.Width <2.8  Sepal.Width        <        2.80
#> 3    4  8 Sepal.Length <5.05 Sepal.Length        <        5.05
head(nodes, 3)
#>   name          var   n       dev       yval is_leaf depth dev_improvement
#> 1    1 Sepal.Length 150 329.58369     setosa   FALSE     0      115.873280
#> 2    2  Sepal.Width  59  66.48185     setosa   FALSE     1       43.216924
#> 3    4 Sepal.Length  12  13.58606 versicolor   FALSE     2        4.083352
#>   prob_setosa prob_versicolor prob_virginica               label
#> 1  0.33333333       0.3333333     0.33333333 Sepal.Length\nn=150
#> 2  0.79661017       0.1864407     0.01694915   Sepal.Width\nn=59
#> 3  0.08333333       0.8333333     0.08333333  Sepal.Length\nn=12
```

These are ordinary data frames — the node `name` values match the edge
`from`/`to` values, so they slot directly into
`igraph::graph_from_data_frame(edges, vertices = nodes)`. Use this route
when you want to prune edges, compute graph statistics, or attach your
own node attributes first.
[`vignette("edgelist-nodelist")`](https://jessebrandtdata.github.io/networkformat/articles/edgelist-nodelist.md)
covers the full workflow.

## Polishing the tree plot

The node and edge attributes support a more annotated rendering: color
internal nodes by split variable and leaves by predicted class, and put
the split condition on each edge.

``` r

tg <- as_tbl_graph(tr) |>
  mutate(fill_var = ifelse(is_leaf, yval, var))

ggraph(tg, layout = "tree") +
  geom_edge_diagonal(colour = "grey60", width = 0.5) +
  geom_edge_diagonal(
    aes(label = ifelse(is.na(split_point), "", paste0(split_op, split_point))),
    angle_calc = "along", label_dodge = unit(3, "mm"),
    label_size = 2.5, label_colour = "grey30", colour = NA) +
  geom_node_label(
    aes(label = label, fill = fill_var),
    size = 2.5, colour = "white", fontface = "bold",
    label.padding = unit(0.25, "lines"), label.r = unit(0.2, "lines")) +
  scale_fill_brewer(palette = "Dark2", name = NULL) +
  theme_graph(base_family = "sans") +
  theme(legend.position = "bottom") +
  labs(title = "Iris classification tree",
       subtitle = "Internal nodes: split variable. Leaves: predicted class. Edges: split rule.")
```

![](visualization_files/figure-html/tree-polished-1.png)

The same recipe works for `rpart` models — `as_tbl_graph(fit)` produces
the same node and edge attributes, so the plotting code transfers
unchanged.

## Random forests

`as_tbl_graph(rf)` puts every tree in one graph as disconnected
components, with a `treenum` attribute on both nodes and edges.

``` r

set.seed(42)
rf <- randomForest::randomForest(Species ~ ., data = iris,
                                 ntree = 9, maxnodes = 6)
tg_rf <- as_tbl_graph(rf)
tg_rf
#> # A tbl_graph: 97 nodes and 88 edges
#> #
#> # A rooted forest with 9 trees
#> #
#> # Node Data: 97 × 8 (active)
#>    name  is_leaf split_var split_var_name split_point prediction treenum label  
#>    <chr> <lgl>       <dbl> <chr>                <dbl>      <dbl>   <int> <chr>  
#>  1 1.1   FALSE           3 Petal.Length          4.75         NA       1 "Petal…
#>  2 1.2   FALSE           3 Petal.Length          2.45         NA       1 "Petal…
#>  3 1.3   FALSE           3 Petal.Length          5.05         NA       1 "Petal…
#>  4 1.4   TRUE           NA NA                   NA             1       1 "setos…
#>  5 1.5   TRUE           NA NA                   NA             2       1 "versi…
#>  6 1.6   FALSE           4 Petal.Width           1.75         NA       1 "Petal…
#>  7 1.7   TRUE           NA NA                   NA             3       1 "virgi…
#>  8 1.8   TRUE           NA NA                   NA             2       1 "versi…
#>  9 1.9   TRUE           NA NA                   NA             3       1 "virgi…
#> 10 2.1   FALSE           4 Petal.Width           0.8          NA       2 "Petal…
#> # ℹ 87 more rows
#> #
#> # Edge Data: 88 × 8
#>    from    to split_var split_point prediction direction treenum split_var_name
#>   <int> <int>     <dbl>       <dbl>      <dbl> <chr>       <int> <chr>         
#> 1     1     2         3        4.75          0 left            1 Petal.Length  
#> 2     2     4         3        2.45          1 left            1 Petal.Length  
#> 3     3     6         3        5.05          0 left            1 Petal.Length  
#> # ℹ 85 more rows
```

### All trees at once

Faceting on `treenum` draws the forest as small multiples — a quick
structural overview of how much the trees differ:

``` r

tg_rf <- tg_rf |>
  mutate(pred_class = rf$classes[prediction],
         fill_var = ifelse(is_leaf, pred_class, split_var_name))

ggraph(tg_rf, layout = "tree") +
  geom_edge_link(colour = "grey70", width = 0.4) +
  geom_node_point(aes(colour = fill_var), size = 3) +
  scale_colour_brewer(palette = "Dark2", name = NULL) +
  facet_nodes(~ treenum, scales = "free") +
  theme_graph(base_family = "sans") +
  theme(legend.position = "bottom") +
  labs(title = "A random forest as small multiples",
       subtitle = "One panel per tree. Points: split variable (internal) or predicted class (leaf).")
```

![](visualization_files/figure-html/rf-facets-1.png)

At this scale, labels would overlap — points colored by split variable
show each tree’s shape and which predictors it uses. For a forest with
hundreds of trees, facet a sample:
`filter(treenum %in% sample(rf$ntree, 9))`.

### One tree in detail

Pass `treenum` to pull a single tree, then label it fully:

``` r

tg1 <- as_tbl_graph(rf, treenum = 1) |>
  mutate(pred_class = rf$classes[prediction],
         display_label = ifelse(is_leaf, pred_class,
                                paste0(split_var_name, "\n<= ", round(split_point, 1))),
         fill_var = ifelse(is_leaf, pred_class, split_var_name))

ggraph(tg1, layout = "dendrogram") +
  geom_edge_elbow(colour = "grey65", width = 0.4) +
  geom_node_label(
    aes(label = display_label, fill = fill_var),
    colour = "black", size = 2.5,
    label.padding = unit(0.25, "lines"), label.r = unit(0.2, "lines")) +
  scale_fill_brewer(palette = "Set2", name = NULL) +
  theme_graph(base_family = "sans") +
  theme(legend.position = "bottom") +
  labs(title = "Tree 1 from the random forest")
```

![](visualization_files/figure-html/rf-single-1.png)

## Boosted models

`xgb.Booster` and `gbm` models convert the same way. Their node
attributes differ slightly — xgboost nodes carry `feature`, `quality`,
and `cover`; gbm nodes carry `split_var_name`, `prediction`, and
`error_reduction` — but `label` and `is_leaf` are always present, so the
minimal recipe is identical:

``` r

dtrain <- xgboost::xgb.DMatrix(
  as.matrix(iris[, 1:4]),
  label = as.integer(iris$Species == "virginica"))
xgb <- xgboost::xgb.train(
  params = list(max_depth = 3, objective = "binary:logistic"),
  data = dtrain, nrounds = 2, verbose = 0)

as_tbl_graph(xgb, treenum = 1) |>
  ggraph(layout = "tree") +
  geom_edge_diagonal(colour = "grey60") +
  geom_node_label(aes(label = label, fill = is_leaf), size = 2.5) +
  scale_fill_brewer(palette = "Set2", name = "Terminal node") +
  theme_graph(base_family = "sans") +
  labs(title = "First tree of an xgboost model")
```

![](visualization_files/figure-html/xgb-1.png)

## Where next

- [`vignette("edgelist-nodelist")`](https://jessebrandtdata.github.io/networkformat/articles/edgelist-nodelist.md)
  — the full
  [`edgelist()`](https://jessebrandtdata.github.io/networkformat/reference/edgelist.md)
  /
  [`nodelist()`](https://jessebrandtdata.github.io/networkformat/reference/nodelist.md)
  workflow for data frames, lists, and vectors, including edge filtering
  and graph statistics.
- [`vignette("networkformat")`](https://jessebrandtdata.github.io/networkformat/articles/networkformat.md)
  — package overview and the `courses` data-frame example.
- The [complete method
  reference](https://jessebrandtdata.github.io/networkformat/articles/complete-method-reference.html)
  on the package site shows every supported model type.
