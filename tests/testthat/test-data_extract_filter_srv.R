sep_data <- data.frame(
  USUBJID = paste0("S", 1:4),
  CMCAT = c("PRIOR MED", "PRIOR MED", "CONCOMITANT MED", "CONCOMITANT MED"),
  PRIORFL = c("Y", "N", "Y", "N")
)

sep_filter <- function(multiple = FALSE) {
  fs <- filter_spec(
    vars = c("CMCAT", "PRIORFL"),
    sep = "~",
    choices = value_choices(sep_data, c("CMCAT", "PRIORFL"), sep = "~"),
    selected = "PRIOR MED~Y",
    multiple = multiple
  )
  fs$dataname <- "ADSL"
  fs
}

# Runs data_extract_filter_srv, applies the given sequence of `col` values
# and returns every update sent to the `vals` widget.
record_vals_updates <- function(filter, cols) {
  updates <- list()
  testthat::local_mocked_bindings(
    # nolint start: object_name_linter.
    updateOptionalSelectInput = function(session, inputId, choices = NULL, selected = NULL, ...) {
      # nolint end
      if (identical(inputId, "vals")) {
        updates[[length(updates) + 1]] <<- list(choices = as.character(choices), selected = selected)
      }
      invisible(NULL)
    },
    .package = "teal.widgets"
  )
  shiny::testServer(
    data_extract_filter_srv,
    args = list(id = "f", datasets = list(ADSL = shiny::reactive(sep_data)), filter = filter),
    {
      for (col in cols) session$setInputs(col = col)
    }
  )
  updates
}

testthat::test_that("data_extract_filter_srv recomputes choices with filter$sep after a column change", {
  updates <- record_vals_updates(
    sep_filter(),
    cols = list(c("CMCAT", "PRIORFL"), "CMCAT", c("CMCAT", "PRIORFL"))
  )
  last <- updates[[length(updates)]]

  testthat::expect_identical(
    last$choices,
    c("PRIOR MED~Y", "PRIOR MED~N", "CONCOMITANT MED~Y", "CONCOMITANT MED~N")
  )
  testthat::expect_identical(last$selected, "PRIOR MED~Y")
})

testthat::test_that("get_initial_filter_values uses filter$sep when choices are not provided", {
  fs <- sep_filter()
  fs$choices <- NULL

  out <- shiny::isolate(
    get_initial_filter_values(fs, datasets = list(ADSL = shiny::reactive(sep_data)))
  )

  testthat::expect_true(all(grepl("~", out$choices, fixed = TRUE)))
  testthat::expect_false(any(grepl(" - ", out$choices, fixed = TRUE)))
})

testthat::test_that("data_extract_filter_srv only sends selected values that are among the new choices", {
  updates <- record_vals_updates(
    sep_filter(),
    cols = list(c("CMCAT", "PRIORFL"), "CMCAT")
  )
  last <- updates[[length(updates)]]

  testthat::expect_identical(last$choices, c("PRIOR MED", "CONCOMITANT MED"))
  testthat::expect_true(all(last$selected %in% last$choices))
})
