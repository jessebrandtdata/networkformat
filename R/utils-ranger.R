# Returns one tree of a ranger forest as a data.frame with one row per node:
# id, left, right, split_var, split_var_name, split_point, split_levels
# (partition splits: level positions sent right), levels_left and
# levels_right (threshold splits on factor or character predictors: the
# level names taking each branch, in covariate.levels order), is_leaf,
# prediction, and prob_<class> columns for probability forests.
.ranger_tree <- function(x, tn) {
  if (!requireNamespace("ranger", quietly = TRUE)) {
    stop("Package 'ranger' is required. Install it with install.packages('ranger').")
  }
  if (is.null(x$forest)) {
    stop("This ranger object has no saved forest. ",
         "Refit it with write.forest = TRUE.")
  }

  ti <- ranger::treeInfo(x, tree = tn)
  var_names <- x$forest$independent.variable.names
  is_leaf <- ti$terminal

  split_var <- as.numeric(match(ti$splitvarName, var_names))
  # Unordered factors in "partition" mode list the level positions sent right
  is_partition <- !is_leaf & !x$forest$is.ordered[pmax(split_var, 1)]
  is_partition[is.na(is_partition)] <- FALSE
  split_raw <- as.character(ti$splitval)
  # The stored double, at full precision: treeInfo() turns splitval into
  # strings when the tree has partition splits
  split_point <- if (is.numeric(ti$splitval)) {
    as.numeric(ti$splitval)
  } else {
    as.numeric(x$forest$split.values[[tn]][ti$nodeID + 1L])
  }
  split_point[is_leaf | is_partition] <- NA_real_
  split_levels <- ifelse(is_partition, split_raw, NA_character_)

  # Threshold splits on factor and character predictors: ranger splits on
  # positions in covariate.levels, levels at positions <= splitval go left
  levels_left <- rep(NA_character_, nrow(ti))
  levels_right <- rep(NA_character_, nrow(ti))
  cov_levels <- x$forest$covariate.levels
  for (i in which(!is_leaf & !is_partition)) {
    lv <- cov_levels[[ti$splitvarName[i]]]
    if (is.null(lv)) next
    n_left <- floor(split_point[i])
    levels_left[i] <- paste(lv[seq_len(n_left)], collapse = ", ")
    levels_right[i] <- paste(lv[-seq_len(n_left)], collapse = ", ")
  }

  prob_cols <- grep("^pred\\.", names(ti), value = TRUE)
  prob <- NULL
  if ("prediction" %in% names(ti)) {
    prediction <- ti$prediction
    if (is.factor(prediction)) prediction <- as.character(prediction)
  } else if (length(prob_cols) > 0L) {
    prob <- as.matrix(ti[, prob_cols, drop = FALSE])
    # treeInfo() orders the pred.* columns as levels[sort(class.values)] and
    # data.frame() mangles their names, so the labels come from the forest
    classes <- x$forest$levels[sort(x$forest$class.values)]
    if (length(classes) != length(prob_cols)) {
      classes <- sub("^pred\\.", "", prob_cols)
    }
    prediction <- rep(NA_character_, nrow(ti))
    prediction[is_leaf] <- classes[max.col(prob[is_leaf, , drop = FALSE],
                                           ties.method = "first")]
    colnames(prob) <- paste0("prob_", classes)
  } else {
    prediction <- rep(NA_real_, nrow(ti))
  }

  out <- data.frame(
    id             = ti$nodeID,
    left           = ti$leftChild,
    right          = ti$rightChild,
    split_var      = split_var,
    split_var_name = ti$splitvarName,
    split_point    = split_point,
    split_levels   = split_levels,
    levels_left    = levels_left,
    levels_right   = levels_right,
    is_leaf        = is_leaf,
    prediction     = prediction,
    stringsAsFactors = FALSE
  )
  if (!is.null(prob)) {
    out <- cbind(out, as.data.frame(prob, optional = TRUE))
  }
  out
}

# Builds one igraph from a forest's trees, naming vertices "treenum.node"
# when more than one tree is requested. A single-leaf tree becomes one
# isolated vertex.
.forest_igraph <- function(x, tree_indices) {
  edges <- edgelist(x, treenum = tree_indices)
  nodes <- nodelist(x, treenum = tree_indices)
  if (length(tree_indices) > 1L) {
    # sprintf() keeps zero-length columns zero-length, so a forest of
    # single-leaf trees yields an empty edge list
    edges$from <- sprintf("%s.%s", edges$treenum, edges$from)
    edges$to   <- sprintf("%s.%s", edges$treenum, edges$to)
    nodes$name <- sprintf("%s.%s", nodes$treenum, nodes$name)
  }
  igraph::graph_from_data_frame(edges, directed = TRUE, vertices = nodes)
}
