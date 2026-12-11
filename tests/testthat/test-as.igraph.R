# Test suite for as.igraph() and as_tbl_graph() methods

# --- as.igraph.tree tests ---

test_that("as.igraph.tree returns igraph object", {
  skip_if_not_installed("tree")
  skip_if_not_installed("igraph")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  g <- igraph::as.igraph(tr)

  expect_true(igraph::is_igraph(g))
  expect_true(igraph::is_directed(g))
})

test_that("as.igraph.tree has correct vertex and edge count", {
  skip_if_not_installed("tree")
  skip_if_not_installed("igraph")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  g <- igraph::as.igraph(tr)
  nl <- nodelist(tr)
  el <- edgelist(tr)

  expect_equal(igraph::vcount(g), nrow(nl))
  expect_equal(igraph::ecount(g), nrow(el))
})

test_that("as.igraph.tree has vertex attributes from nodelist", {
  skip_if_not_installed("tree")
  skip_if_not_installed("igraph")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  g <- igraph::as.igraph(tr)

  vattrs <- igraph::vertex_attr_names(g)
  expect_true("var" %in% vattrs)
  expect_true("is_leaf" %in% vattrs)
  expect_true("label" %in% vattrs)
  expect_true("n" %in% vattrs)
})

test_that("as.igraph.tree has edge attributes from edgelist", {
  skip_if_not_installed("tree")
  skip_if_not_installed("igraph")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  g <- igraph::as.igraph(tr)

  eattrs <- igraph::edge_attr_names(g)
  expect_true("label" %in% eattrs)
  expect_true("split_var" %in% eattrs)
  expect_true("split_op" %in% eattrs)
})

# --- as.igraph.randomForest tests ---

test_that("as.igraph.randomForest treenum=1 returns single igraph", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("igraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3)
  g <- igraph::as.igraph(rf, treenum = 1)

  expect_true(igraph::is_igraph(g))
  expect_true(igraph::is_directed(g))
  # Single tree should have treenum attribute on vertices
  expect_true("treenum" %in% igraph::vertex_attr_names(g))
})

test_that("as.igraph.randomForest treenum=NULL returns combined graph", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("igraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3)
  g <- igraph::as.igraph(rf, treenum = NULL)

  expect_true(igraph::is_igraph(g))
  # Should have 3 disconnected components
  expect_equal(igraph::components(g)$no, 3)
  # treenum attribute should be present on vertices
  expect_true("treenum" %in% igraph::vertex_attr_names(g))
  expect_equal(sort(unique(igraph::V(g)$treenum)), c(1, 2, 3))
})

test_that("as.igraph.randomForest multiple treenum returns combined graph", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("igraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 5)
  g <- igraph::as.igraph(rf, treenum = c(2, 4))

  expect_true(igraph::is_igraph(g))
  expect_equal(igraph::components(g)$no, 2)
  expect_equal(sort(unique(igraph::V(g)$treenum)), c(2, 4))
})

test_that("as.igraph.randomForest has vertex attributes", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("igraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 2)
  g <- igraph::as.igraph(rf, treenum = 1)

  vattrs <- igraph::vertex_attr_names(g)
  expect_true("is_leaf" %in% vattrs)
  expect_true("label" %in% vattrs)
  expect_true("prediction" %in% vattrs)
})

test_that("as.igraph.randomForest combined graph has correct total nodes", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("igraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3)

  # Count nodes per tree
  n1 <- nrow(nodelist(rf, treenum = 1))
  n2 <- nrow(nodelist(rf, treenum = 2))
  n3 <- nrow(nodelist(rf, treenum = 3))

  g <- igraph::as.igraph(rf, treenum = NULL)
  expect_equal(igraph::vcount(g), n1 + n2 + n3)
})

# --- as_tbl_graph tests ---

test_that("as_tbl_graph.tree returns tbl_graph", {
  skip_if_not_installed("tree")
  skip_if_not_installed("tidygraph")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  tg <- tidygraph::as_tbl_graph(tr)

  expect_s3_class(tg, "tbl_graph")
})

test_that("as_tbl_graph.randomForest returns tbl_graph", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("tidygraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 2)
  tg <- tidygraph::as_tbl_graph(rf, treenum = 1)

  expect_s3_class(tg, "tbl_graph")
})

test_that("as_tbl_graph.randomForest treenum=NULL returns combined tbl_graph", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("tidygraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 2)
  tg <- tidygraph::as_tbl_graph(rf, treenum = NULL)

  expect_s3_class(tg, "tbl_graph")
})

# --- as.igraph.rpart tests ---

test_that("as.igraph.rpart returns igraph with correct counts", {
  skip_if_not_installed("rpart")
  skip_if_not_installed("igraph")

  fit <- rpart::rpart(Species ~ ., data = iris)
  g <- igraph::as.igraph(fit)

  expect_true(igraph::is_igraph(g))
  expect_true(igraph::is_directed(g))
  expect_equal(igraph::vcount(g), nrow(nodelist(fit)))
  expect_equal(igraph::ecount(g), nrow(edgelist(fit)))
})

test_that("as.igraph.rpart has vertex attributes from nodelist", {
  skip_if_not_installed("rpart")
  skip_if_not_installed("igraph")

  fit <- rpart::rpart(Species ~ ., data = iris)
  g <- igraph::as.igraph(fit)

  vattrs <- igraph::vertex_attr_names(g)
  expect_true("var" %in% vattrs)
  expect_true("is_leaf" %in% vattrs)
  expect_true("label" %in% vattrs)
})

test_that("as_tbl_graph.rpart returns tbl_graph", {
  skip_if_not_installed("rpart")
  skip_if_not_installed("tidygraph")

  fit <- rpart::rpart(Species ~ ., data = iris)
  tg <- tidygraph::as_tbl_graph(fit)

  expect_s3_class(tg, "tbl_graph")
})

# --- as.igraph.xgb.Booster tests ---

test_that("as.igraph.xgb.Booster treenum=1 returns igraph", {
  skip_if_not_installed("xgboost")
  skip_if_not_installed("igraph")

  set.seed(12)
  dm <- xgboost::xgb.DMatrix(as.matrix(iris[, 1:4]),
                               label = as.integer(iris$Species) - 1)
  bst <- xgboost::xgb.train(list(max_depth = 2, num_class = 3,
                                   objective = "multi:softmax"),
                              dm, nrounds = 2, verbose = 0)
  g <- igraph::as.igraph(bst, treenum = 1)

  expect_true(igraph::is_igraph(g))
  expect_true(igraph::is_directed(g))
  expect_equal(igraph::vcount(g), nrow(nodelist(bst, treenum = 1)))
  expect_equal(igraph::ecount(g), nrow(edgelist(bst, treenum = 1)))
})

test_that("as.igraph.xgb.Booster treenum=NULL returns combined graph", {
  skip_if_not_installed("xgboost")
  skip_if_not_installed("igraph")

  set.seed(12)
  dm <- xgboost::xgb.DMatrix(as.matrix(iris[, 1:4]),
                               label = as.integer(iris$Species) - 1)
  bst <- xgboost::xgb.train(list(max_depth = 2, num_class = 3,
                                   objective = "multi:softmax"),
                              dm, nrounds = 1, verbose = 0)
  g <- igraph::as.igraph(bst, treenum = NULL)

  expect_true(igraph::is_igraph(g))
  expect_true(igraph::vcount(g) > 0)
})

test_that("as_tbl_graph.xgb.Booster returns tbl_graph", {
  skip_if_not_installed("xgboost")
  skip_if_not_installed("tidygraph")

  set.seed(12)
  dm <- xgboost::xgb.DMatrix(as.matrix(iris[, 1:4]),
                               label = as.integer(iris$Species) - 1)
  bst <- xgboost::xgb.train(list(max_depth = 2, num_class = 3,
                                   objective = "multi:softmax"),
                              dm, nrounds = 1, verbose = 0)
  tg <- tidygraph::as_tbl_graph(bst, treenum = 1)

  expect_s3_class(tg, "tbl_graph")
})

test_that("as.igraph.xgb.Booster handles all-stump model as isolated vertices", {
  skip_if_not_installed("xgboost")
  skip_if_not_installed("igraph")

  data(agaricus.train, package = "xgboost")
  dtrain <- xgboost::xgb.DMatrix(data = agaricus.train$data,
                                   label = agaricus.train$label)
  # Large gamma blocks every split: leaves only, so the graph has vertices
  # (one leaf per round) but no edges.
  bst <- xgboost::xgb.train(
    params = list(max_depth = 6, gamma = 1e6, objective = "binary:logistic"),
    data = dtrain, nrounds = 2, verbose = 0)
  g <- igraph::as.igraph(bst)

  expect_true(igraph::is_igraph(g))
  expect_equal(igraph::ecount(g), 0L)
  expect_equal(igraph::vcount(g), nrow(nodelist(bst)))
})

# --- as.igraph.gbm tests ---

test_that("as.igraph.gbm treenum=1 returns igraph", {
  skip_if_not_installed("gbm")
  skip_if_not_installed("igraph")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars,
                     distribution = "gaussian", n.trees = 3,
                     interaction.depth = 2, n.minobsinnode = 3)
  )
  g <- igraph::as.igraph(fit, treenum = 1)

  expect_true(igraph::is_igraph(g))
  expect_true(igraph::is_directed(g))
  expect_equal(igraph::vcount(g), nrow(nodelist(fit, treenum = 1)))
  expect_equal(igraph::ecount(g), nrow(edgelist(fit, treenum = 1)))
})

test_that("as.igraph.gbm treenum=NULL returns combined graph", {
  skip_if_not_installed("gbm")
  skip_if_not_installed("igraph")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars,
                     distribution = "gaussian", n.trees = 3,
                     interaction.depth = 2, n.minobsinnode = 3)
  )
  g <- igraph::as.igraph(fit, treenum = NULL)

  expect_true(igraph::is_igraph(g))
  expect_equal(igraph::components(g)$no, 3)
})

test_that("as_tbl_graph.gbm returns tbl_graph", {
  skip_if_not_installed("gbm")
  skip_if_not_installed("tidygraph")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars,
                     distribution = "gaussian", n.trees = 2,
                     interaction.depth = 2, n.minobsinnode = 3)
  )
  tg <- tidygraph::as_tbl_graph(fit, treenum = 1)

  expect_s3_class(tg, "tbl_graph")
})

# --- treenum validation tests ---

test_that("as.igraph.randomForest validates treenum range", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("igraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3)

  expect_error(igraph::as.igraph(rf, treenum = 0), "treenum must be between")
  expect_error(igraph::as.igraph(rf, treenum = 10), "treenum must be between")
})

test_that("as.igraph.xgb.Booster validates treenum range", {
  skip_if_not_installed("xgboost")
  skip_if_not_installed("igraph")

  set.seed(12)
  dm <- xgboost::xgb.DMatrix(as.matrix(iris[, 1:4]),
                               label = as.integer(iris$Species) - 1)
  bst <- xgboost::xgb.train(list(max_depth = 2, num_class = 3,
                                   objective = "multi:softmax"),
                              dm, nrounds = 1, verbose = 0)

  expect_error(igraph::as.igraph(bst, treenum = 0), "treenum must be between")
  expect_error(igraph::as.igraph(bst, treenum = 100), "treenum must be between")
})

test_that("as.igraph.gbm validates treenum range", {
  skip_if_not_installed("gbm")
  skip_if_not_installed("igraph")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars,
                     distribution = "gaussian", n.trees = 3,
                     interaction.depth = 2, n.minobsinnode = 3)
  )

  expect_error(igraph::as.igraph(fit, treenum = 0), "treenum must be between")
  expect_error(igraph::as.igraph(fit, treenum = 10), "treenum must be between")
})

# --- edge-attribute tests ---

test_that("as.igraph.randomForest has edge attributes", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("igraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 2)
  g <- igraph::as.igraph(rf, treenum = 1)

  eattrs <- igraph::edge_attr_names(g)
  expect_true("split_var" %in% eattrs)
  expect_true("split_point" %in% eattrs)
  expect_true("prediction" %in% eattrs)
})

test_that("as.igraph.rpart has edge attributes", {
  skip_if_not_installed("rpart")
  skip_if_not_installed("igraph")

  fit <- rpart::rpart(Species ~ ., data = iris)
  g <- igraph::as.igraph(fit)

  eattrs <- igraph::edge_attr_names(g)
  expect_true("label" %in% eattrs)
  expect_true("split_var" %in% eattrs)
  expect_true("split_op" %in% eattrs)
})

test_that("as.igraph.xgb.Booster has edge attributes", {
  skip_if_not_installed("xgboost")
  skip_if_not_installed("igraph")

  set.seed(12)
  dm <- xgboost::xgb.DMatrix(as.matrix(iris[, 1:4]),
                               label = as.integer(iris$Species) - 1)
  bst <- xgboost::xgb.train(list(max_depth = 2, num_class = 3,
                                   objective = "multi:softmax"),
                              dm, nrounds = 1, verbose = 0)
  g <- igraph::as.igraph(bst, treenum = 1)

  eattrs <- igraph::edge_attr_names(g)
  expect_true("feature" %in% eattrs)
  expect_true("split" %in% eattrs)
  expect_true("quality" %in% eattrs)
})

test_that("as.igraph.gbm has edge attributes", {
  skip_if_not_installed("gbm")
  skip_if_not_installed("igraph")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars,
                     distribution = "gaussian", n.trees = 2,
                     interaction.depth = 2, n.minobsinnode = 3)
  )
  g <- igraph::as.igraph(fit, treenum = 1)

  eattrs <- igraph::edge_attr_names(g)
  expect_true("split_var" %in% eattrs)
  expect_true("split_point" %in% eattrs)
  expect_true("prediction" %in% eattrs)
})

# --- ecount cross-check tests ---

test_that("as.igraph.randomForest combined ecount matches sum of per-tree edgelists", {
  skip_if_not_installed("randomForest")
  skip_if_not_installed("igraph")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3)
  g <- igraph::as.igraph(rf, treenum = NULL)

  total_edges <- sum(vapply(1:3, function(tn) nrow(edgelist(rf, treenum = tn)),
                            integer(1)))
  expect_equal(igraph::ecount(g), total_edges)
})

test_that("as.igraph.gbm combined ecount matches sum of per-tree edgelists", {
  skip_if_not_installed("gbm")
  skip_if_not_installed("igraph")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars,
                     distribution = "gaussian", n.trees = 3,
                     interaction.depth = 2, n.minobsinnode = 3)
  )
  g <- igraph::as.igraph(fit, treenum = NULL)

  total_edges <- sum(vapply(1:3, function(tn) nrow(edgelist(fit, treenum = tn)),
                            integer(1)))
  expect_equal(igraph::ecount(g), total_edges)
})

# --- ranger tests ---

test_that("as.igraph.ranger treenum=1 returns one tree", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("igraph")

  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 3, max.depth = 3)
  g <- igraph::as.igraph(rg, treenum = 1)
  ti <- ranger::treeInfo(rg, 1)

  expect_true(igraph::is_igraph(g))
  expect_true(igraph::is_directed(g))
  expect_equal(igraph::vcount(g), nrow(ti))
  expect_equal(igraph::components(g)$no, 1)
  expect_true("treenum" %in% igraph::vertex_attr_names(g))
})

test_that("as.igraph.ranger treenum=NULL names vertices treenum.node", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("igraph")

  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 3, max.depth = 3)
  g <- igraph::as.igraph(rg)

  expect_equal(igraph::components(g)$no, 3)
  expect_true(all(c("1.0", "2.0", "3.0") %in% igraph::V(g)$name))
  expect_equal(sort(unique(igraph::V(g)$treenum)), c(1, 2, 3))
})

test_that("as_tbl_graph.ranger returns a tbl_graph", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("igraph")
  skip_if_not_installed("tidygraph")

  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 2, max.depth = 3)
  tg <- tidygraph::as_tbl_graph(rg, treenum = c(1, 2))

  expect_s3_class(tg, "tbl_graph")
  expect_equal(igraph::components(tg)$no, 2)
})

ranger_single_leaf_fixture <- function() {
  set.seed(7)
  d <- data.frame(y = factor(c(rep("common", 58), rep("rare", 2))),
                  x = rnorm(60))
  rg <- ranger::ranger(y ~ x, d, num.trees = 30)
  ti <- lapply(seq_len(30), function(tn) ranger::treeInfo(rg, tree = tn))
  list(rg = rg, ti = ti)
}

test_that("as.igraph.ranger handles forests with single-leaf trees", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("igraph")

  fx <- ranger_single_leaf_fixture()
  n_nodes <- vapply(fx$ti, nrow, integer(1))
  single <- which(n_nodes == 1L)
  expect_true(length(single) > 0L)
  expect_true(any(n_nodes > 1L))

  g <- igraph::as.igraph(fx$rg)

  expect_equal(igraph::vcount(g), sum(n_nodes))
  expect_equal(igraph::vcount(g), nrow(nodelist(fx$rg)))
  expect_equal(igraph::components(g)$no, 30)
  expect_setequal(igraph::V(g)$name,
                  unlist(lapply(seq_len(30), function(tn) {
                    paste0(tn, ".", fx$ti[[tn]]$nodeID)
                  })))
  isolated <- igraph::V(g)$name[igraph::degree(g) == 0]
  expect_setequal(isolated, paste0(single, ".0"))
  expect_equal(igraph::ecount(g),
               2L * sum(vapply(fx$ti, function(t) sum(!t$terminal),
                               integer(1))))
})

test_that("as.igraph.ranger handles forests of only single-leaf trees", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("igraph")

  set.seed(3)
  rg <- ranger::ranger(y ~ x, data.frame(y = rep(1, 30), x = rnorm(30)),
                       num.trees = 3)
  expect_true(all(vapply(1:3, function(tn) {
    nrow(ranger::treeInfo(rg, tree = tn)) == 1L
  }, logical(1))))

  g <- igraph::as.igraph(rg)
  expect_equal(igraph::vcount(g), 3)
  expect_equal(igraph::ecount(g), 0)
  expect_equal(igraph::components(g)$no, 3)
  expect_setequal(igraph::V(g)$name, c("1.0", "2.0", "3.0"))

  g1 <- igraph::as.igraph(rg, treenum = 2)
  expect_equal(igraph::vcount(g1), 1)
  expect_equal(igraph::ecount(g1), 0)
  expect_equal(igraph::V(g1)$name, "0")
})

test_that("as.igraph.ranger handles one requested single-leaf tree", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("igraph")

  fx <- ranger_single_leaf_fixture()
  tn <- which(vapply(fx$ti, nrow, integer(1)) == 1L)[1]

  g <- igraph::as.igraph(fx$rg, treenum = tn)
  expect_equal(igraph::vcount(g), 1)
  expect_equal(igraph::ecount(g), 0)
  expect_equal(igraph::V(g)$name, "0")
})

test_that("as_tbl_graph.ranger handles single-leaf trees", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("igraph")
  skip_if_not_installed("tidygraph")

  fx <- ranger_single_leaf_fixture()
  n_nodes <- vapply(fx$ti, nrow, integer(1))
  tg <- tidygraph::as_tbl_graph(fx$rg)
  expect_s3_class(tg, "tbl_graph")
  expect_equal(igraph::vcount(tg), sum(n_nodes))
  expect_equal(igraph::components(tg)$no, 30)

  tg1 <- tidygraph::as_tbl_graph(fx$rg, treenum = which(n_nodes == 1L)[1])
  expect_equal(igraph::vcount(tg1), 1)

  set.seed(3)
  rg_leaf <- ranger::ranger(y ~ x, data.frame(y = rep(1, 30), x = rnorm(30)),
                            num.trees = 3)
  tg_leaf <- tidygraph::as_tbl_graph(rg_leaf)
  expect_equal(igraph::vcount(tg_leaf), 3)
  expect_equal(igraph::components(tg_leaf)$no, 3)
})
