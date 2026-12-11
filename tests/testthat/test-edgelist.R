# Test suite for edgelist() generic and methods

test_that("edgelist.randomForest produces data frame with expected structure", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3)
  el <- edgelist(rf)

  expect_s3_class(el, "data.frame")
  expect_true(nrow(el) > 0)
  expect_true(all(c("from", "to", "treenum") %in% names(el)))
  expect_equal(length(unique(el$treenum)), 3)
})

test_that("edgelist.randomForest includes direction column", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 1)
  el <- edgelist(rf)

  expect_true("direction" %in% names(el))
  expect_equal(sort(unique(el$direction)), c("left", "right"))
  # Each internal node produces one left and one right edge
  expect_equal(sum(el$direction == "left"), sum(el$direction == "right"))
})

test_that("edgelist.randomForest includes split variable names", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf <- randomForest::randomForest(mpg ~ cyl + disp + hp, data = mtcars, ntree = 2)
  el <- edgelist(rf)

  expect_true("split_var_name" %in% names(el))
  expect_type(el$split_var_name, "character")
  expect_true(all(el$split_var_name %in% c("cyl", "disp", "hp")))
})

test_that("edgelist.data.frame method returns data frame with from and to", {
  el <- edgelist(courses)

  expect_s3_class(el, "data.frame")
  expect_true(all(c("from", "to") %in% names(el)))
  expect_equal(nrow(el), nrow(courses))
})

test_that("edgelist.data.frame handles custom source and target columns", {
  df <- data.frame(
    from = c("A", "B", "C"),
    to = c("B", "C", "D")
  )
  el <- edgelist(df, source_cols = 1, target_cols = 2)

  expect_s3_class(el, "data.frame")
  expect_equal(el$from, c("A", "B", "C"))
  expect_equal(el$to, c("B", "C", "D"))
})

test_that("edgelist.tree produces data frame with from, to, label columns", {
  skip_if_not_installed("tree")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  el <- edgelist(tr)

  expect_s3_class(el, "data.frame")
  expect_true(all(c("from", "to", "label") %in% names(el)))
  expect_true(nrow(el) > 0)
})

test_that("edgelist.default raises error for unsupported types", {
  expect_error(
    edgelist(as.formula(y ~ x)),
    "does not support"
  )
})

test_that("edgelist generic dispatches to correct method", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 1)
  df <- data.frame(from = 1:3, to = 2:4)

  # Should dispatch to edgelist.randomForest
  rf_result <- edgelist(rf)
  expect_true("treenum" %in% names(rf_result))

  # Should dispatch to edgelist.data.frame
  df_result <- edgelist(df)
  expect_true("from" %in% names(df_result))
})

test_that("edgelist.randomForest handles single tree forest", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf_single <- randomForest::randomForest(Species ~ ., data = iris, ntree = 1)
  el <- edgelist(rf_single)

  expect_s3_class(el, "data.frame")
  expect_equal(unique(el$treenum), 1)
  expect_true(all(el$from > 0L))
  expect_true(all(el$to > 0L))
})

test_that("edgelist.randomForest validates model structure", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf <- randomForest::randomForest(mpg ~ ., data = mtcars, ntree = 2)
  el <- edgelist(rf)

  # Check all edges have valid from and to
  expect_true(all(!is.na(el$from)))
  expect_true(all(!is.na(el$to)))
  expect_true(all(el$from > 0))
  expect_true(all(el$to > 0))
})

test_that("edgelist.tree validates tree structure", {
  skip_if_not_installed("tree")

  tr <- tree::tree(Species ~ ., data = iris)
  el <- edgelist(tr)

  # Edges should form a valid tree (n_nodes = n_edges + 1)
  n_nodes <- length(unique(c(el$from, el$to)))
  n_edges <- nrow(el)
  expect_equal(n_nodes, n_edges + 1)

  # All labels should be non-empty
  expect_true(all(nchar(el$label) > 0))
})

test_that("edgelist.data.frame removes NAs by default (na.rm = TRUE)", {
  df_with_na <- data.frame(
    source = c("A", "B", NA, "D"),
    target = c("B", "C", "D", NA)
  )
  el <- edgelist(df_with_na)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 2)
  expect_false(any(is.na(el$from)))
  expect_false(any(is.na(el$to)))
})

test_that("edgelist.data.frame preserves NAs with na.rm = FALSE", {
  df_with_na <- data.frame(
    source = c("A", "B", NA, "D"),
    target = c("B", "C", "D", NA)
  )
  el <- edgelist(df_with_na, na.rm = FALSE)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 4)
  expect_true(any(is.na(el$from)))
  expect_true(any(is.na(el$to)))
})

test_that("edgelist.data.frame na.rm works with multiple target columns", {
  el <- edgelist(courses, source_cols = course,
                 target_cols = c(prereq, crosslist))

  # NAs from missing prereqs/crosslists should be dropped
  expect_false(any(is.na(el$from)))
  expect_false(any(is.na(el$to)))
  expect_true(nrow(el) < nrow(courses) * 2) # Some rows have NA crosslists
})

test_that("edgelist.data.frame handles multiple target columns", {
  el <- edgelist(courses, source_cols = 2, target_cols = c(3, 5), na.rm = FALSE)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), nrow(courses) * 2)
  expect_true(all(c("from", "to") %in% names(el)))
})

# --- tidyselect tests ---

test_that("edgelist.data.frame accepts bare column names", {
  el <- edgelist(courses, source_cols = course, target_cols = prereq, na.rm = FALSE)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), nrow(courses))
  expect_equal(el$from, courses$course)
  expect_equal(el$to, courses$prereq)
})

test_that("edgelist.data.frame accepts string column names", {
  el <- edgelist(courses, source_cols = "course", target_cols = "prereq", na.rm = FALSE)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), nrow(courses))
  expect_equal(el$from, courses$course)
  expect_equal(el$to, courses$prereq)
})

test_that("edgelist.data.frame accepts multiple bare target columns", {
  el <- edgelist(courses, source_cols = course, target_cols = c(prereq, crosslist),
                 na.rm = FALSE, dedupe = FALSE)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), nrow(courses) * 2)
  expect_true(all(c("from", "to") %in% names(el)))
})

# --- attr_cols and metadata column tests ---

test_that("edgelist.data.frame includes from_col and to_col metadata", {
  el <- edgelist(courses, source_cols = course, target_cols = prereq, na.rm = FALSE)

  expect_true(all(c("from_col", "to_col") %in% names(el)))
  expect_true(all(el$from_col == "course"))
  expect_true(all(el$to_col == "prereq"))
})

test_that("edgelist.data.frame default attr_cols keeps all remaining columns", {
  el <- edgelist(courses, source_cols = course, target_cols = prereq, na.rm = FALSE)

  # courses has: dept, course, prereq, prereq2, crosslist, credits, level
  # source=course, target=prereq -> remaining: dept, prereq2, crosslist, credits, level
  expect_true(all(c("dept", "prereq2", "crosslist", "credits", "level") %in% names(el)))
  expect_equal(el$dept, courses$dept)
  expect_equal(el$credits, courses$credits)
})

test_that("edgelist.data.frame attr_cols = c() keeps only from, to, metadata", {
  el <- edgelist(courses, source_cols = course, target_cols = prereq,
                 attr_cols = c())

  expect_equal(names(el), c("from", "to", "from_col", "to_col"))
})

test_that("edgelist.data.frame attr_cols selects specific columns", {
  el <- edgelist(courses, source_cols = course, target_cols = prereq,
                 attr_cols = c(dept, credits))

  expect_true("dept" %in% names(el))
  expect_true("credits" %in% names(el))
  expect_false("crosslist" %in% names(el))
  expect_false("level" %in% names(el))
})

test_that("edgelist.data.frame attr_cols works with tidyselect helpers", {
  el <- edgelist(courses, source_cols = course, target_cols = prereq,
                 attr_cols = starts_with("c"))

  # starts_with("c") matches: crosslist, credits
  expect_true("crosslist" %in% names(el))
  expect_true("credits" %in% names(el))
  expect_false("dept" %in% names(el))
  expect_false("level" %in% names(el))
})

test_that("edgelist.data.frame multi-target has correct to_col per block", {
  el <- edgelist(courses, source_cols = course, target_cols = c(prereq, crosslist),
                 na.rm = FALSE, dedupe = FALSE)

  n <- nrow(courses)
  expect_equal(nrow(el), n * 2)
  # First n rows from prereq, next n from crosslist
  expect_true(all(el$to_col[seq_len(n)] == "prereq"))
  expect_true(all(el$to_col[(n + 1):(n * 2)] == "crosslist"))
  # from_col is always "course"
  expect_true(all(el$from_col == "course"))
})

test_that("edgelist.data.frame multi-source x multi-target Cartesian product", {
  df <- data.frame(
    a = c("x", "y"),
    b = c("p", "q"),
    c = c("m", "n"),
    w = c(1, 2)
  )
  el <- edgelist(df, source_cols = c(a, b), target_cols = c(c), attr_cols = w)

  # 2 source cols * 1 target col * 2 rows = 4 rows

  expect_equal(nrow(el), 4)
  expect_equal(el$from_col, c("a", "a", "b", "b"))
  expect_true(all(el$to_col == "c"))
  expect_equal(el$from, c("x", "y", "p", "q"))
  expect_equal(el$to, c("m", "n", "m", "n"))
  expect_equal(el$w, c(1, 2, 1, 2))
})

test_that("edgelist.data.frame handles zero-row input", {
  df <- data.frame(from = character(0), to = character(0), w = numeric(0))
  el <- edgelist(df)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 0)
  expect_true(all(c("from", "to", "from_col", "to_col") %in% names(el)))
})

test_that("edgelist.data.frame all-columns-consumed leaves no attr columns", {
  df <- data.frame(a = 1:3, b = 4:6)
  el <- edgelist(df, source_cols = a, target_cols = b)

  # Both columns consumed --- default attr_cols=NULL yields no extra columns
  expect_equal(names(el), c("from", "to", "from_col", "to_col"))
})

test_that("edgelist.data.frame attributes replicate across multi-target", {
  el <- edgelist(courses, source_cols = course, target_cols = c(prereq, crosslist),
                 attr_cols = credits, na.rm = FALSE, dedupe = FALSE)

  # credits should be replicated identically in both blocks
  n <- nrow(courses)
  expect_equal(el$credits[seq_len(n)], courses$credits)
  expect_equal(el$credits[(n + 1):(n * 2)], courses$credits)
})

# --- symmetric_cols tests ---

test_that("edgelist.data.frame symmetric_cols adds directed column", {
  el <- edgelist(courses, source_cols = course,
                 target_cols = c(prereq, crosslist),
                 symmetric_cols = crosslist, na.rm = FALSE, dedupe = FALSE)

  expect_true("directed" %in% names(el))
  # prereq edges should be directed
  expect_true(all(el$directed[el$to_col == "prereq"]))
  # crosslist edges should be undirected
  expect_false(any(el$directed[el$to_col == "crosslist"]))
})

test_that("edgelist.data.frame no directed column when symmetric_cols omitted", {
  el <- edgelist(courses, source_cols = course,
                 target_cols = c(prereq, crosslist), na.rm = FALSE)

  expect_false("directed" %in% names(el))
})

test_that("edgelist.data.frame symmetric_cols errors for non-target columns", {
  expect_error(
    edgelist(courses, source_cols = course,
             target_cols = prereq,
             symmetric_cols = crosslist),
    "symmetric_cols not found in target_cols"
  )
})

test_that("edgelist.data.frame symmetric_cols works with na.rm", {
  el <- edgelist(courses, source_cols = course,
                 target_cols = c(prereq, crosslist),
                 symmetric_cols = crosslist, dedupe = FALSE)

  expect_true("directed" %in% names(el))
  # NAs should be removed
  expect_false(any(is.na(el$from)))
  expect_false(any(is.na(el$to)))
})

# --- treenum argument tests ---

test_that("edgelist.randomForest treenum extracts specific trees", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 5)

  el1 <- edgelist(rf, treenum = 1)
  expect_equal(unique(el1$treenum), 1)

  el13 <- edgelist(rf, treenum = c(1, 3))
  expect_equal(sort(unique(el13$treenum)), c(1, 3))
})

test_that("edgelist.randomForest treenum NULL returns all trees", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3)

  el_all <- edgelist(rf, treenum = NULL)
  el_default <- edgelist(rf)
  expect_equal(el_all, el_default)
})

test_that("edgelist.randomForest treenum validates range", {
  skip_if_not_installed("randomForest")

  set.seed(12)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3)

  expect_error(edgelist(rf, treenum = 0), "treenum must be between")
  expect_error(edgelist(rf, treenum = 4), "treenum must be between")
  expect_error(edgelist(rf, treenum = integer(0)), "treenum must be between")
  expect_error(edgelist(rf, treenum = NA), "treenum must be between")
})

# --- edgelist.tree split parsing tests ---

test_that("edgelist.tree returns parsed split columns", {
  skip_if_not_installed("tree")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  el <- edgelist(tr)

  expect_true(all(c("split_var", "split_op", "split_point") %in% names(el)))
  expect_type(el$split_var, "character")
  expect_type(el$split_op, "character")
  expect_type(el$split_point, "double")
})

test_that("edgelist.tree split_var matches variable in label", {
  skip_if_not_installed("tree")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  el <- edgelist(tr)

  # Every label should start with the split_var
  for (i in seq_len(nrow(el))) {
    expect_true(startsWith(el$label[i], el$split_var[i]))
  }
})

test_that("edgelist.tree numeric splits have correct op and point", {
  skip_if_not_installed("tree")

  tr <- tree::tree(mpg ~ cyl + disp + hp, data = mtcars)
  el <- edgelist(tr)

  # All splits on numeric data should have op and point
  numeric_rows <- !is.na(el$split_op)
  expect_true(any(numeric_rows))
  expect_true(all(el$split_op[numeric_rows] %in% c("<", ">")))
  expect_true(all(!is.na(el$split_point[numeric_rows])))
})

test_that("edgelist.tree label column is unchanged", {
  skip_if_not_installed("tree")

  tr <- tree::tree(Species ~ Sepal.Length + Sepal.Width, data = iris)
  el <- edgelist(tr)

  # label should still be non-empty strings
  expect_true(all(nchar(el$label) > 0))
  # For numeric splits, label should contain the split var and a space
  numeric_rows <- !is.na(el$split_op)
  expect_true(all(grepl(" ", el$label[numeric_rows])))
})

test_that("edgelist.tree categorical splits have NA split_op and split_point", {
  skip_if_not_installed("tree")

  # Use a factor predictor to produce categorical splits
  dat <- data.frame(
    y = c(1, 1, 1, 2, 2, 2, 3, 3, 3, 1, 2, 3),
    x = factor(c("a", "a", "a", "b", "b", "b", "c", "c", "c", "a", "b", "c"))
  )
  tr <- tryCatch(tree::tree(y ~ x, data = dat), error = function(e) NULL)
  skip_if(is.null(tr), "tree could not fit a categorical split")

  el <- edgelist(tr)
  cat_rows <- grepl("^:", el$label)

  if (any(cat_rows)) {
    expect_true(all(is.na(el$split_op[cat_rows])))
    expect_true(all(is.na(el$split_point[cat_rows])))
  }
})

test_that("edgelist.tree returns 0 rows for stump (single root node)", {
  skip_if_not_installed("tree")

  # Constant response produces a stump (root only, no splits)
  dat <- data.frame(y = rep(1, 20), x = seq_len(20))
  tr <- tryCatch(tree::tree(y ~ x, data = dat), error = function(e) NULL)
  skip_if(is.null(tr), "tree could not fit a stump")

  el <- edgelist(tr)
  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 0)
  expect_true(all(c("from", "to", "label", "split_var",
                     "split_op", "split_point") %in% names(el)))
})

# --- dedupe tests ---

test_that("edgelist.data.frame symmetric edges auto-deduped by default", {
  el <- edgelist(courses, source_cols = course,
                 target_cols = c(prereq, crosslist),
                 symmetric_cols = crosslist, attr_cols = c())

  # Undirected edges should have from <= to (lexicographic)
  undirected <- el[!el$directed, ]
  expect_true(all(as.character(undirected$from) <= as.character(undirected$to)))
})

test_that("edgelist.data.frame dedupe = FALSE preserves both directions", {
  el <- edgelist(courses, source_cols = course,
                 target_cols = crosslist,
                 symmetric_cols = crosslist, attr_cols = c(),
                 dedupe = FALSE)

  el_deduped <- edgelist(courses, source_cols = course,
                         target_cols = crosslist,
                         symmetric_cols = crosslist, attr_cols = c(),
                         dedupe = TRUE)

  expect_true(nrow(el) >= nrow(el_deduped))
})

# --- attr_cols overlap warning ---

test_that("edgelist.data.frame warns when attr_cols overlaps source/target", {
  expect_warning(
    edgelist(courses, source_cols = course, target_cols = prereq,
             attr_cols = c(course, dept)),
    "attr_cols overlaps with source/target"
  )
})

# --- weights tests (data.frame) ---

test_that("edgelist.data.frame weights = FALSE (default) has no weight column", {
  el <- edgelist(courses)
  expect_false("weight" %in% names(el))
})

test_that("edgelist.data.frame weights = TRUE adds weight column", {
  df <- data.frame(
    a = c("X", "X", "Y", "X"),
    b = c("Y", "Y", "Z", "Z")
  )
  el <- edgelist(df, weights = TRUE)

  expect_true("weight" %in% names(el))
  expect_type(el$weight, "integer")
  # X->Y appears twice, Y->Z once, X->Z once
  expect_equal(nrow(el), 3)
  expect_equal(el$weight[el$from == "X" & el$to == "Y"], 2L)
  expect_equal(el$weight[el$from == "Y" & el$to == "Z"], 1L)
})

test_that("edgelist.data.frame weights applied after na.rm", {
  df <- data.frame(
    a = c("X", "X", NA),
    b = c("Y", "Y", "Z")
  )
  el <- edgelist(df, weights = TRUE)

  # NA row removed first, then X->Y collapsed
  expect_equal(nrow(el), 1)
  expect_equal(el$weight, 2L)
})

test_that("edgelist.data.frame weights applied after symmetric dedupe", {
  df <- data.frame(
    a = c("X", "Y", "X"),
    b = c("Y", "X", "Y")
  )
  # Symmetric dedupe drops Y->X (Y > X), leaving 2 X->Y rows; weights collapses
  el <- edgelist(df, symmetric_cols = b, weights = TRUE, attr_cols = c())

  undirected <- el[!el$directed, ]
  expect_equal(nrow(undirected), 1)
  expect_equal(undirected$weight, 2L)
})

test_that("edgelist.data.frame weights keeps rows with different attributes", {
  df <- data.frame(
    a = c("X", "X"),
    b = c("Y", "Y"),
    w = c(10, 20)
  )
  el <- edgelist(df, weights = TRUE)

  # Different w values -> distinct rows, each with weight 1
  expect_equal(nrow(el), 2)
  expect_equal(el$weight, c(1L, 1L))
})

test_that("edgelist.data.frame weights collapses fully identical rows", {
  df <- data.frame(
    a = c("X", "X", "X"),
    b = c("Y", "Y", "Y"),
    w = c(10, 10, 20)
  )
  el <- edgelist(df, weights = TRUE)

  # Two identical rows (w=10) collapse; the w=20 row stays separate
  expect_equal(nrow(el), 2)
  expect_equal(el$weight[el$w == 10], 2L)
  expect_equal(el$weight[el$w == 20], 1L)
})

# --- vector edgelist tests ---

test_that("edgelist on character vector creates sequential edges", {
  el <- edgelist(c("A", "B", "C", "D"))

  expect_s3_class(el, "data.frame")
  expect_equal(el$from, c("A", "B", "C"))
  expect_equal(el$to, c("B", "C", "D"))
  expect_equal(nrow(el), 3)
})

test_that("edgelist on numeric vector creates sequential edges", {
  el <- edgelist(1:5)

  expect_s3_class(el, "data.frame")
  expect_equal(el$from, 1:4)
  expect_equal(el$to, 2:5)
})

test_that("edgelist on integer vector works", {
  el <- edgelist(c(10L, 20L, 30L))

  expect_equal(el$from, c(10L, 20L))
  expect_equal(el$to, c(20L, 30L))
})

test_that("edgelist on factor vector works", {
  el <- edgelist(factor(c("a", "b", "c")))

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 2)
})

test_that("edgelist on length-2 vector returns one edge", {
  el <- edgelist(c("A", "B"))

  expect_equal(nrow(el), 1)
  expect_equal(el$from, "A")
  expect_equal(el$to, "B")
})

test_that("edgelist on length-1 vector errors", {
  expect_error(edgelist(c("A")), "at least 2 elements")
})

test_that("edgelist on empty vector errors", {
  expect_error(edgelist(character(0)), "at least 2 elements")
})

test_that("edgelist vector with weights collapses duplicates", {
  el <- edgelist(c("A", "B", "A", "B", "C"), weights = TRUE)

  expect_true("weight" %in% names(el))
  # Edges: A->B, B->A, A->B, B->C; A->B appears 2x, B->A 1x, B->C 1x
  expect_equal(nrow(el), 3)
  expect_equal(el$weight[el$from == "A" & el$to == "B"], 2L)
  expect_equal(el$weight[el$from == "B" & el$to == "A"], 1L)
  expect_equal(el$weight[el$from == "B" & el$to == "C"], 1L)
})

test_that("edgelist vector without weights has no weight column", {
  el <- edgelist(c("A", "B", "A", "B"))
  expect_false("weight" %in% names(el))
})

test_that("edgelist vector with repeated adjacent pair and weights", {
  el <- edgelist(c(1, 2, 1, 2, 1, 2), weights = TRUE)

  # Edges: 1->2, 2->1, 1->2, 2->1, 1->2
  # 1->2 appears 3x, 2->1 appears 2x
  expect_equal(nrow(el), 2)
  expect_equal(el$weight[el$from == 1 & el$to == 2], 3L)
  expect_equal(el$weight[el$from == 2 & el$to == 1], 2L)
})

# --- edgelist.rpart tests ---

test_that("edgelist.rpart produces data frame with expected columns", {
  skip_if_not_installed("rpart")

  fit <- rpart::rpart(Species ~ ., data = iris)
  el <- edgelist(fit)

  expect_s3_class(el, "data.frame")
  expect_true(all(c("from", "to", "label", "split_var", "split_op",
                     "split_point") %in% names(el)))
  expect_true(nrow(el) > 0)
})

test_that("edgelist.rpart forms a valid tree", {
  skip_if_not_installed("rpart")

  fit <- rpart::rpart(Species ~ ., data = iris)
  el <- edgelist(fit)

  # n_nodes = n_edges + 1
  n_nodes <- length(unique(c(el$from, el$to)))
  expect_equal(n_nodes, nrow(el) + 1)
})

test_that("edgelist.rpart node IDs match nodelist", {
  skip_if_not_installed("rpart")

  fit <- rpart::rpart(Species ~ ., data = iris)
  el <- edgelist(fit)
  nl <- nodelist(fit)

  edge_nodes <- sort(unique(c(el$from, el$to)))
  expect_true(all(edge_nodes %in% nl$name))
})

test_that("edgelist.rpart split_op values are < or >=", {
  skip_if_not_installed("rpart")

  # Use all-numeric predictors to ensure numeric splits
  fit <- rpart::rpart(mpg ~ cyl + disp + hp, data = mtcars)
  el <- edgelist(fit)

  numeric_rows <- !is.na(el$split_op)
  expect_true(any(numeric_rows))
  expect_true(all(el$split_op[numeric_rows] %in% c("<", ">=")))
  expect_true(all(!is.na(el$split_point[numeric_rows])))
})

test_that("edgelist.rpart stump returns empty data.frame", {
  skip_if_not_installed("rpart")

  stump <- rpart::rpart(Species ~ ., data = iris,
                         control = rpart::rpart.control(cp = 1))
  el <- edgelist(stump)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 0)
  expect_true(all(c("from", "to", "label", "split_var", "split_op",
                     "split_point") %in% names(el)))
})

test_that("edgelist.rpart regression tree works", {
  skip_if_not_installed("rpart")

  fit <- rpart::rpart(mpg ~ ., data = mtcars)
  el <- edgelist(fit)

  expect_s3_class(el, "data.frame")
  expect_true(nrow(el) > 0)
  expect_type(el$split_point, "double")
})

test_that("edgelist.rpart label contains split_var", {
  skip_if_not_installed("rpart")

  fit <- rpart::rpart(Species ~ ., data = iris)
  el <- edgelist(fit)

  # Each numeric-split label should contain the variable name
  numeric_rows <- !is.na(el$split_op)
  for (i in which(numeric_rows)) {
    expect_true(grepl(el$split_var[i], el$label[i], fixed = TRUE))
  }
})

test_that("edgelist.rpart handles categorical splits", {
  skip_if_not_installed("rpart")

  # Build dataset with a strong categorical predictor
  set.seed(12)
  n <- 200
  df <- data.frame(
    y = factor(c(rep("A", 100), rep("B", 100))),
    color = factor(c(rep("red", 50), rep("green", 50),
                     rep("blue", 50), rep("yellow", 50))),
    score = rnorm(n)
  )
  fit <- rpart::rpart(y ~ color + score, data = df,
                       control = rpart::rpart.control(cp = 0.001))
  el <- edgelist(fit)

  # If there are categorical splits, split_op and split_point should be NA
  cat_rows <- is.na(el$split_op)
  if (any(cat_rows)) {
    expect_true(all(is.na(el$split_point[cat_rows])))
  }
})

# --- edgelist.xgb.Booster tests ---

test_that("edgelist.xgb.Booster produces data frame with expected columns", {
  skip_if_not_installed("xgboost")

  data(agaricus.train, package = "xgboost")
  dtrain <- xgboost::xgb.DMatrix(data = agaricus.train$data,
                                   label = agaricus.train$label)
  bst <- xgboost::xgb.train(
    params = list(max_depth = 2, objective = "binary:logistic"),
    data = dtrain, nrounds = 2, verbose = 0)
  el <- edgelist(bst)

  expect_s3_class(el, "data.frame")
  expect_true(all(c("from", "to", "feature", "split", "quality",
                     "cover", "treenum") %in% names(el)))
  expect_true(nrow(el) > 0)
})

test_that("edgelist.xgb.Booster string IDs are globally unique", {
  skip_if_not_installed("xgboost")

  data(agaricus.train, package = "xgboost")
  dtrain <- xgboost::xgb.DMatrix(data = agaricus.train$data,
                                   label = agaricus.train$label)
  bst <- xgboost::xgb.train(
    params = list(max_depth = 3, objective = "binary:logistic"),
    data = dtrain, nrounds = 3, verbose = 0)
  el <- edgelist(bst)

  # All to-nodes should be unique (each child has exactly one parent)
  expect_equal(length(unique(el$to)), length(el$to))
})

test_that("edgelist.xgb.Booster treenum filters correctly", {
  skip_if_not_installed("xgboost")

  data(agaricus.train, package = "xgboost")
  dtrain <- xgboost::xgb.DMatrix(data = agaricus.train$data,
                                   label = agaricus.train$label)
  bst <- xgboost::xgb.train(
    params = list(max_depth = 2, objective = "binary:logistic"),
    data = dtrain, nrounds = 5, verbose = 0)

  el1 <- edgelist(bst, treenum = 1)
  expect_equal(unique(el1$treenum), 1L)

  el13 <- edgelist(bst, treenum = c(1, 3))
  expect_equal(sort(unique(el13$treenum)), c(1L, 3L))
})

test_that("edgelist.xgb.Booster treenum NULL returns all trees", {
  skip_if_not_installed("xgboost")

  data(agaricus.train, package = "xgboost")
  dtrain <- xgboost::xgb.DMatrix(data = agaricus.train$data,
                                   label = agaricus.train$label)
  bst <- xgboost::xgb.train(
    params = list(max_depth = 2, objective = "binary:logistic"),
    data = dtrain, nrounds = 3, verbose = 0)

  el_null <- edgelist(bst, treenum = NULL)
  el_default <- edgelist(bst)
  expect_equal(el_null, el_default)
})

test_that("edgelist.xgb.Booster treenum validates range", {
  skip_if_not_installed("xgboost")

  data(agaricus.train, package = "xgboost")
  dtrain <- xgboost::xgb.DMatrix(data = agaricus.train$data,
                                   label = agaricus.train$label)
  bst <- xgboost::xgb.train(
    params = list(max_depth = 2, objective = "binary:logistic"),
    data = dtrain, nrounds = 2, verbose = 0)

  expect_error(edgelist(bst, treenum = 0), "treenum must be between")
  expect_error(edgelist(bst, treenum = 10), "treenum must be between")
  expect_error(edgelist(bst, treenum = integer(0)), "treenum must be between")
  expect_error(edgelist(bst, treenum = NA), "treenum must be between")
})

test_that("edgelist.xgb.Booster multi-class model works", {
  skip_if_not_installed("xgboost")

  X <- as.matrix(iris[, 1:4])
  y <- as.integer(iris$Species) - 1L
  dtrain <- xgboost::xgb.DMatrix(data = X, label = y)
  bst <- xgboost::xgb.train(
    params = list(objective = "multi:softmax", num_class = 3, max_depth = 3),
    data = dtrain, nrounds = 2, verbose = 0)
  el <- edgelist(bst)

  # 3 classes * 2 rounds = 6 trees
  expect_equal(length(unique(el$treenum)), 6)
})

test_that("edgelist.xgb.Booster returns typed empty data.frame for all-stump ensemble", {
  skip_if_not_installed("xgboost")

  data(agaricus.train, package = "xgboost")
  dtrain <- xgboost::xgb.DMatrix(data = agaricus.train$data,
                                   label = agaricus.train$label)
  # A large gamma (min split loss) blocks every split, so each round is a
  # single leaf node with no internal nodes and therefore no edges.
  bst <- xgboost::xgb.train(
    params = list(max_depth = 6, gamma = 1e6, objective = "binary:logistic"),
    data = dtrain, nrounds = 2, verbose = 0)
  el <- edgelist(bst)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 0L)
  expect_equal(names(el),
               c("from", "to", "feature", "split", "quality", "cover", "treenum"))
  # Column types are preserved even with zero rows
  expect_type(el$from, "character")
  expect_type(el$to, "character")
  expect_type(el$split, "double")
  expect_type(el$quality, "double")
  expect_type(el$cover, "double")
  expect_type(el$treenum, "integer")
})

# --- edgelist.gbm tests ---

test_that("edgelist.gbm produces data frame with expected columns", {
  skip_if_not_installed("gbm")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars, distribution = "gaussian",
                     n.trees = 3, interaction.depth = 2, n.minobsinnode = 3)
  )
  el <- edgelist(fit)

  expect_s3_class(el, "data.frame")
  expect_true(all(c("from", "to", "split_var", "split_point", "prediction",
                     "treenum", "split_var_name") %in% names(el)))
  expect_true(nrow(el) > 0)
})

test_that("edgelist.gbm excludes missing-sentinel nodes", {
  skip_if_not_installed("gbm")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars, distribution = "gaussian",
                     n.trees = 5, interaction.depth = 3, n.minobsinnode = 3)
  )

  for (tn in 1:5) {
    el_t <- edgelist(fit, treenum = tn)
    nl_t <- nodelist(fit, treenum = tn)
    n_internal <- nrow(el_t) / 2
    expected_real <- 2 * n_internal + 1
    expect_equal(nrow(nl_t), expected_real)
  }
})

test_that("edgelist.gbm treenum filters correctly", {
  skip_if_not_installed("gbm")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars, distribution = "gaussian",
                     n.trees = 5, interaction.depth = 2, n.minobsinnode = 3)
  )

  el1 <- edgelist(fit, treenum = 1)
  expect_equal(unique(el1$treenum), 1L)

  el13 <- edgelist(fit, treenum = c(1, 3))
  expect_equal(sort(unique(el13$treenum)), c(1L, 3L))
})

test_that("edgelist.gbm treenum NULL returns all trees", {
  skip_if_not_installed("gbm")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars, distribution = "gaussian",
                     n.trees = 3, interaction.depth = 2, n.minobsinnode = 3)
  )

  el_null <- edgelist(fit, treenum = NULL)
  el_default <- edgelist(fit)
  expect_equal(el_null, el_default)
})

test_that("edgelist.gbm treenum validates range", {
  skip_if_not_installed("gbm")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars, distribution = "gaussian",
                     n.trees = 3, interaction.depth = 2, n.minobsinnode = 3)
  )

  expect_error(edgelist(fit, treenum = 0), "treenum must be between")
  expect_error(edgelist(fit, treenum = 10), "treenum must be between")
  expect_error(edgelist(fit, treenum = integer(0)), "treenum must be between")
  expect_error(edgelist(fit, treenum = NA), "treenum must be between")
})

test_that("edgelist.gbm node IDs match nodelist", {
  skip_if_not_installed("gbm")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(mpg ~ ., data = mtcars, distribution = "gaussian",
                     n.trees = 3, interaction.depth = 3, n.minobsinnode = 3)
  )

  for (tn in 1:3) {
    el_t <- edgelist(fit, treenum = tn)
    nl_t <- nodelist(fit, treenum = tn)
    edge_nodes <- sort(unique(c(el_t$from, el_t$to)))
    expect_true(all(edge_nodes %in% nl_t$name))
  }
})

test_that("edgelist.gbm classification works", {
  skip_if_not_installed("gbm")

  set.seed(12)
  df <- data.frame(y = as.numeric(iris$Species == "setosa"),
                   x1 = iris$Sepal.Length, x2 = iris$Petal.Length)
  suppressWarnings(
    fit <- gbm::gbm(y ~ ., data = df, distribution = "bernoulli",
                     n.trees = 3, interaction.depth = 2, n.minobsinnode = 5)
  )
  el <- edgelist(fit)

  expect_s3_class(el, "data.frame")
  expect_true(nrow(el) > 0)
})

test_that("edgelist.gbm multinomial creates K trees per round", {
  skip_if_not_installed("gbm")

  set.seed(12)
  suppressWarnings(
    fit <- gbm::gbm(Species ~ ., data = iris, distribution = "multinomial",
                     n.trees = 3, interaction.depth = 2, n.minobsinnode = 5)
  )

  # 3 classes * 3 rounds = 9 physical trees
  n_physical <- length(fit$trees)
  expect_equal(n_physical, 9)

  el <- edgelist(fit)
  expect_equal(length(unique(el$treenum)), 9)
})

# --- edgelist.list tests ---

test_that("edgelist.list simple named list produces correct edges", {
  el <- edgelist(list(a = 1, b = 2))

  expect_s3_class(el, "data.frame")
  expect_equal(names(el), c("from", "to", "depth"))
  expect_equal(nrow(el), 2)
  expect_equal(el$from, c("root", "root"))
  expect_equal(el$to, c("root/a", "root/b"))
  expect_equal(el$depth, c(1L, 1L))
})

test_that("edgelist.list nested list produces correct edges", {
  el <- edgelist(list(a = list(b = 1, c = 2), d = 3))

  expect_equal(nrow(el), 4)
  expect_equal(el$from, c("root", "root/a", "root/a", "root"))
  expect_equal(el$to, c("root/a", "root/a/b", "root/a/c", "root/d"))
  expect_equal(el$depth, c(1L, 2L, 2L, 1L))
})

test_that("edgelist.list deeply nested verifies depth column", {
  el <- edgelist(list(a = list(b = list(c = list(d = 1)))))

  expect_equal(nrow(el), 4)
  expect_equal(el$depth, 1:4)
  expect_equal(el$to[4], "root/a/b/c/d")
})

test_that("edgelist.list unnamed elements use positional indices", {
  el <- edgelist(list(1, 2, list(3)))

  expect_equal(nrow(el), 4)
  expect_equal(el$to[1], "root/[[1]]")
  expect_equal(el$to[2], "root/[[2]]")
  expect_equal(el$to[3], "root/[[3]]")
  expect_equal(el$to[4], "root/[[3]]/[[1]]")
})

test_that("edgelist.list mixed named and unnamed elements", {
  el <- edgelist(list(a = 1, 2, b = 3))

  expect_equal(nrow(el), 3)
  expect_equal(el$to, c("root/a", "root/[[2]]", "root/b"))
})

test_that("edgelist.list empty list returns zero-row data.frame", {
  el <- edgelist(list())

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 0)
  expect_equal(names(el), c("from", "to", "depth"))
})

test_that("edgelist.list single element list produces one edge", {
  el <- edgelist(list(a = 1))

  expect_equal(nrow(el), 1)
  expect_equal(el$from, "root")
  expect_equal(el$to, "root/a")
})

test_that("edgelist.list max_depth limits node depth", {
  # list: root(0) -> a(1) -> b(2) -> c(3)
  x <- list(a = list(b = list(c = 1)))

  # max_depth = 0: root only, no edges
  el0 <- edgelist(x, max_depth = 0)
  expect_equal(nrow(el0), 0)

  # max_depth = 1: include nodes up to depth 1 (root + children)
  el1 <- edgelist(x, max_depth = 1)
  expect_equal(nrow(el1), 1)
  expect_equal(el1$depth, 1L)

  # max_depth = 2: include nodes up to depth 2
  el2 <- edgelist(x, max_depth = 2)
  expect_equal(nrow(el2), 2)
  expect_equal(el2$depth, c(1L, 2L))

  # max_depth = NULL (unlimited): all 3 edges
  el_all <- edgelist(x)
  expect_equal(nrow(el_all), 3)
})

test_that("edgelist.list custom name_root", {
  el <- edgelist(list(a = 1), name_root = "top")

  expect_equal(el$from, "top")
  expect_equal(el$to, "top/a")
})

test_that("edgelist.list S3 object emits fallthrough message", {
  fit <- lm(Sepal.Length ~ Sepal.Width, data = iris)

  expect_message(edgelist(fit), "No edgelist method for class")
  el <- suppressMessages(edgelist(fit))
  expect_s3_class(el, "data.frame")
  expect_true(nrow(el) > 0)
  # lm objects have named components like coefficients, residuals, etc.
  expect_true("root/coefficients" %in% el$to)
})

test_that("edgelist.list plain list produces no message", {
  expect_silent(edgelist(list(a = 1, b = 2)))
})

test_that("edgelist.list escapes / in name_root", {
  el <- edgelist(list(a = 1), name_root = "my/root")
  expect_equal(el$from, "my%2Froot")
  expect_equal(el$to, "my%2Froot/a")
})

test_that("edgelist.list NA names use positional fallback", {
  x <- list(1, 2)
  names(x) <- c("a", NA)
  el <- edgelist(x)

  expect_equal(el$to[2], "root/[[2]]")
})

test_that("edgelist.list escapes / in element names", {
  el <- edgelist(list("a/b" = 1, c = list("d/e" = 2)))

  expect_equal(el$to[1], "root/a%2Fb")
  expect_equal(el$to[3], "root/c/d%2Fe")
  # No ambiguity with nested path root/c
  expect_false("root/a/b" %in% el$to)
})

test_that("edgelist.list grows edge accumulator past initial buffer capacity", {
  # The accumulator starts with 64 slots and doubles when exceeded; a flat
  # list of 100 elements forces at least one growth and must still bind
  # every edge in order.
  n <- 100L
  el <- edgelist(as.list(seq_len(n)))

  expect_equal(nrow(el), n)
  expect_true(all(el$from == "root"))
  expect_equal(el$to[1], "root/[[1]]")
  expect_equal(el$to[n], paste0("root/[[", n, "]]"))
  expect_true(all(el$depth == 1L))
})

# --- ranger tests ---

test_that("edgelist.ranger returns the randomForest edge columns", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("randomForest")

  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 3, max.depth = 3)
  rf <- randomForest::randomForest(Species ~ ., data = iris, ntree = 3,
                                   maxnodes = 5)
  el <- edgelist(rg)

  expect_s3_class(el, "data.frame")
  expect_identical(names(el)[seq_along(edgelist(rf))], names(edgelist(rf)))
  expect_true("label" %in% names(el))
  expect_equal(sort(unique(el$treenum)), 1:3)
})

test_that("edgelist.ranger edges match ranger::treeInfo", {
  skip_if_not_installed("ranger")

  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 2, max.depth = 3)
  ti <- ranger::treeInfo(rg, tree = 2)
  el <- edgelist(rg, treenum = 2)
  internal <- ti[!ti$terminal, ]

  expect_equal(nrow(el), 2L * nrow(internal))
  expect_setequal(paste(el$from, el$to),
                  c(paste(internal$nodeID, internal$leftChild),
                    paste(internal$nodeID, internal$rightChild)))
  left <- el[el$direction == "left", ]
  expect_equal(left$to, internal$leftChild[match(left$from, internal$nodeID)])
  expect_equal(el$split_var_name,
               internal$splitvarName[match(el$from, internal$nodeID)])
  expect_equal(el$split_point,
               internal$splitval[match(el$from, internal$nodeID)])
  expect_equal(rg$forest$independent.variable.names[el$split_var],
               el$split_var_name)
  expect_true(all(el$treenum == 2L))
})

test_that("edgelist.ranger prediction keeps the class label or numeric value", {
  skip_if_not_installed("ranger")

  set.seed(12)
  cls <- ranger::ranger(Species ~ ., data = iris, num.trees = 1, max.depth = 2)
  el_cls <- edgelist(cls)
  leaf_pred <- el_cls$prediction[!is.na(el_cls$prediction)]
  expect_type(el_cls$prediction, "character")
  expect_true(all(leaf_pred %in% levels(iris$Species)))

  reg <- ranger::ranger(Sepal.Length ~ ., data = iris, num.trees = 1,
                        max.depth = 2)
  el_reg <- edgelist(reg)
  ti <- ranger::treeInfo(reg, 1)
  expect_type(el_reg$prediction, "double")
  expect_equal(el_reg$prediction, ti$prediction[match(el_reg$to, ti$nodeID)])
})

test_that("edgelist.ranger labels numeric splits with <= and >", {
  skip_if_not_installed("ranger")

  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 1, max.depth = 2)
  el <- edgelist(rg)
  root <- el[el$from == 0, ]

  expect_equal(root$label[root$direction == "left"],
               paste(root$split_var_name[1], "<=", root$split_point[1]))
  expect_equal(root$label[root$direction == "right"],
               paste(root$split_var_name[1], ">", root$split_point[1]))
})

test_that("edgelist.ranger carries partition splits verbatim in label", {
  skip_if_not_installed("ranger")

  set.seed(3)
  df <- data.frame(f = factor(sample(letters[1:5], 200, TRUE)),
                   x = stats::rnorm(200))
  df$y <- stats::rnorm(200) + 3 * (df$f %in% c("a", "c"))
  rg <- ranger::ranger(y ~ ., data = df, num.trees = 1, max.depth = 2,
                       respect.unordered.factors = "partition")
  ti <- ranger::treeInfo(rg, 1)
  el <- edgelist(rg)
  fac <- el[el$split_var_name == "f", ]
  skip_if(nrow(fac) == 0L, "no factor split in this tree")

  expect_type(el$split_point, "double")
  expect_true(all(is.na(fac$split_point)))
  levels_right <- ti$splitval[match(fac$from, ti$nodeID)]
  expect_equal(fac$label[fac$direction == "right"],
               paste("f in", levels_right[fac$direction == "right"]))
  expect_equal(fac$label[fac$direction == "left"],
               paste("f not in", levels_right[fac$direction == "left"]))
  num <- el[el$split_var_name == "x", ]
  expect_false(anyNA(num$split_point))
})

test_that("edgelist.ranger names the levels each edge takes on an ordered-mode factor split", {
  skip_if_not_installed("ranger")

  set.seed(1)
  d <- data.frame(f = factor(sample(letters[1:5], 200, TRUE)))
  d$y <- c(a = 5, b = 1, c = 4, d = 2, e = 3)[as.character(d$f)] +
    stats::rnorm(200, sd = .1)
  rg <- ranger::ranger(y ~ f, d, num.trees = 1, max.depth = 1,
                       respect.unordered.factors = "order")
  ti <- ranger::treeInfo(rg, 1)
  el <- edgelist(rg)
  leaf <- predict(rg, d, type = "terminalNodes")$predictions[, 1]
  left_child <- ti$leftChild[ti$nodeID == 0]
  levels_left <- unique(as.character(d$f[leaf == left_child]))
  levels_right <- unique(as.character(d$f[leaf != left_child]))
  label_levels <- function(lab) strsplit(sub("^f in ", "", lab), ", ")[[1]]

  expect_setequal(label_levels(el$label[el$direction == "left"]), levels_left)
  expect_setequal(label_levels(el$label[el$direction == "right"]),
                  levels_right)
  expect_match(el$label, "^f in ")
})

# Walks each row of `data` down tree `tn` using only the edge list and the
# row's own values; returns the 0-based leaf ID reached per row.
route_by_edgelist <- function(el, data, tn) {
  edges <- el[el$treenum == tn, , drop = FALSE]
  takes_edge <- function(edge, value, column) {
    var <- edge$split_var_name
    lab <- edge$label
    if (is.na(edge$split_point)) {
      # Partition split: label lists level positions in levels(column)
      pos <- as.integer(strsplit(sub("^.* in ", "", lab), ",")[[1]])
      in_set <- match(as.character(value), levels(factor(column))) %in% pos
      return(if (startsWith(lab, paste(var, "not in"))) !in_set else in_set)
    }
    if (startsWith(lab, paste(var, "in "))) {
      lvls <- strsplit(sub(paste0("^", var, " in "), "", lab), ", ")[[1]]
      return(as.character(value) %in% lvls)
    }
    x <- if (is.logical(column)) as.numeric(value) else
      if (is.numeric(column)) value else
        match(as.character(value), levels(factor(column)))
    if (startsWith(lab, paste(var, "<="))) x <= edge$split_point
    else x > edge$split_point
  }
  vapply(seq_len(nrow(data)), function(i) {
    node <- 0
    repeat {
      out <- edges[edges$from == node, , drop = FALSE]
      if (nrow(out) == 0L) return(node)
      taken <- vapply(seq_len(nrow(out)), function(k) {
        column <- data[[out$split_var_name[k]]]
        takes_edge(out[k, ], column[i], column)
      }, logical(1))
      if (sum(taken) != 1L) return(NA_real_)
      node <- out$to[taken]
    }
  }, numeric(1))
}

test_that("edgelist.ranger routes every row to ranger's terminal node", {
  skip_if_not_installed("ranger")

  set.seed(2)
  n <- 300
  d <- data.frame(
    num = stats::rnorm(n),
    uf  = factor(sample(c("p", "q", "r", "s"), n, TRUE)),
    of  = factor(sample(c("lo", "mid", "hi"), n, TRUE),
                 levels = c("lo", "mid", "hi"), ordered = TRUE),
    ch  = sample(c("u", "v", "w"), n, TRUE),
    lg  = sample(c(TRUE, FALSE), n, TRUE),
    stringsAsFactors = FALSE
  )
  d$y <- d$num + c(p = 2, q = -1, r = 0, s = 3)[as.character(d$uf)] +
    as.integer(d$of) + c(u = 1, v = -2, w = 0)[d$ch] + d$lg +
    stats::rnorm(n, sd = .3)

  for (mode in c("ignore", "order", "partition")) {
    rg <- ranger::ranger(y ~ ., data = d, num.trees = 5, max.depth = 4,
                         respect.unordered.factors = mode, seed = 1)
    el <- edgelist(rg)
    expect_true(all(c("num", "uf", "of", "ch", "lg") %in% el$split_var_name),
                info = mode)
    terminal <- predict(rg, d, type = "terminalNodes")$predictions
    for (tn in seq_len(rg$num.trees)) {
      expect_equal(route_by_edgelist(el, d, tn), terminal[, tn],
                   info = paste(mode, "tree", tn))
    }
  }
})

test_that("edgelist.ranger split_point is treeInfo's splitval on factor threshold splits", {
  skip_if_not_installed("ranger")

  set.seed(2)
  d <- data.frame(f = factor(sample(letters[1:5], 200, TRUE)),
                  x = stats::rnorm(200))
  d$y <- c(a = 5, b = 1, c = 4, d = 2, e = 3)[as.character(d$f)] + d$x
  rg <- ranger::ranger(y ~ ., d, num.trees = 2, max.depth = 3,
                       respect.unordered.factors = "order")
  el <- edgelist(rg)
  fac <- el[el$split_var_name == "f", ]
  expect_gt(nrow(fac), 0L)
  splitval <- unlist(lapply(seq_len(nrow(fac)), function(i) {
    ti <- ranger::treeInfo(rg, fac$treenum[i])
    ti$splitval[ti$nodeID == fac$from[i]]
  }))
  expect_equal(fac$split_point, splitval)
})

test_that("edgelist.ranger validates treenum", {
  skip_if_not_installed("ranger")

  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 2)
  expect_error(edgelist(rg, treenum = 3), "treenum must be between 1 and 2")
})

test_that("edgelist.ranger errors when the forest was not saved", {
  skip_if_not_installed("ranger")

  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 2,
                       write.forest = FALSE)
  expect_error(edgelist(rg), "write.forest")
})

test_that("edgelist.ranger returns no rows for single-leaf trees", {
  skip_if_not_installed("ranger")

  set.seed(7)
  d <- data.frame(y = factor(c(rep("common", 58), rep("rare", 2))),
                  x = rnorm(60))
  rg <- ranger::ranger(y ~ x, d, num.trees = 30)
  ti <- lapply(seq_len(30), function(tn) ranger::treeInfo(rg, tree = tn))
  n_split <- vapply(ti, function(t) sum(!t$terminal), integer(1))
  expect_true(any(n_split == 0L))
  expect_true(any(n_split > 0L))

  el <- edgelist(rg)

  expect_equal(nrow(el), 2L * sum(n_split))
  expect_false(any(el$treenum %in% which(n_split == 0L)))
  for (tn in which(n_split > 0L)) {
    one <- edgelist(rg, treenum = tn)
    part <- el[el$treenum == tn, , drop = FALSE]
    rownames(part) <- NULL
    expect_equal(part, one)
    parents <- ti[[tn]][!ti[[tn]]$terminal, ]
    expect_setequal(paste(one$from, one$to),
                    paste(rep(parents$nodeID, 2L),
                          c(parents$leftChild, parents$rightChild)))
  }
})

test_that("edgelist.ranger on only single-leaf trees has the usual columns", {
  skip_if_not_installed("ranger")

  set.seed(7)
  d <- data.frame(y = c(rep(1, 30), rnorm(30)), x = rnorm(60))
  rg_split <- ranger::ranger(y ~ x, d, num.trees = 2)
  rg_leaf <- ranger::ranger(y ~ x, d[1:30, ], num.trees = 3)
  expect_true(all(vapply(1:3, function(tn) {
    nrow(ranger::treeInfo(rg_leaf, tree = tn)) == 1L
  }, logical(1))))

  reference <- edgelist(rg_split)
  el <- edgelist(rg_leaf)

  expect_s3_class(el, "data.frame")
  expect_equal(nrow(el), 0L)
  expect_identical(names(el), names(reference))
  expect_identical(lapply(el, class), lapply(reference, class))
  expect_equal(nrow(edgelist(rg_leaf, treenum = 2)), 0L)
})

test_that("edgelist.ranger probability forest predicts the most probable class", {
  skip_if_not_installed("ranger")

  set.seed(12)
  rg <- ranger::ranger(Species ~ ., data = iris, num.trees = 2, max.depth = 2,
                       probability = TRUE, replace = FALSE,
                       sample.fraction = 1)
  el <- edgelist(rg)
  terminal <- predict(rg, iris, type = "terminalNodes")$predictions
  checked <- 0L

  for (tn in 1:2) {
    ti <- ranger::treeInfo(rg, tn)
    et <- el[el$treenum == tn, ]
    to_leaf <- ti$terminal[match(et$to, ti$nodeID)]
    expect_true(all(is.na(et$prediction[!to_leaf])))
    for (i in which(to_leaf)) {
      counts <- table(iris$Species[terminal[, tn] == et$to[i]])
      expect_true(et$prediction[i] %in% names(counts)[counts == max(counts)])
      checked <- checked + 1L
    }
  }
  expect_gt(checked, 0L)
})

test_that("edgelist.ranger probability forest predictions carry the real class labels", {
  skip_if_not_installed("ranger")

  set.seed(5)
  y <- factor(sample(c("c-d", "a b", "1x"), 150, TRUE),
              levels = c("c-d", "a b", "1x"))
  d <- data.frame(y = y, x = stats::rnorm(150), z = stats::rnorm(150))
  rp <- ranger::ranger(y ~ ., d, num.trees = 3, max.depth = 3,
                       probability = TRUE, replace = FALSE,
                       sample.fraction = 1)
  el <- edgelist(rp)
  terminal <- predict(rp, d, type = "terminalNodes")$predictions
  checked <- 0L

  for (tn in 1:3) {
    ti <- ranger::treeInfo(rp, tn)
    et <- el[el$treenum == tn, ]
    to_leaf <- ti$terminal[match(et$to, ti$nodeID)]
    for (i in which(to_leaf)) {
      counts <- table(d$y[terminal[, tn] == et$to[i]])
      expect_true(et$prediction[i] %in% names(counts)[counts == max(counts)])
      checked <- checked + 1L
    }
  }
  expect_gt(checked, 0L)
  expect_true(all(el$prediction[!is.na(el$prediction)] %in% levels(d$y)))
})

test_that("edgelist.ranger split_point is the stored numeric threshold", {
  skip_if_not_installed("ranger")

  set.seed(21)
  d <- data.frame(x = stats::rnorm(300), z = stats::runif(300))
  d$y <- d$x + d$z + stats::rnorm(300)
  rg <- ranger::ranger(y ~ ., d, num.trees = 5, max.depth = 4)
  el <- edgelist(rg)

  for (tn in 1:5) {
    ti <- ranger::treeInfo(rg, tn)
    et <- el[el$treenum == tn, ]
    expect_identical(et$split_point, ti$splitval[match(et$from, ti$nodeID)])
  }
})
