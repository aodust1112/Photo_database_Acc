#!/usr/bin/env Rscript
usage <- "Rscript scripts/fit_aci.R --install-deps | [--input FILE] [--out-dir DIR] [--local-only | --publish-to-ntfy]"

fit_curve <- function(x) {
  warnings <- character()
  row <- data.frame(curve_id=x$curve_id[1], status="failed", n_used=0L,
                    Vcmax=NA_real_, Jmax=NA_real_, Rd=NA_real_, RMSE=NA_real_, error="")
  points <- NULL
  result <- tryCatch(withCallingHandlers({
    x[-1] <- lapply(x[-1], as.numeric)
    if (any(!is.finite(as.matrix(x[-1]))) || anyDuplicated(x$point_index) ||
        any(x$point_index %% 1 != 0 | x$point_index < 1) || any(x$Qin < 0) ||
        length(unique(x$Ci)) < 4) stop("Check numeric fields, indices and Ci coverage")
    x <- x[order(x$Ci), ]
    f <- plantecophys::fitaci(x, varnames=list(ALEAF="A", Ci="Ci", Tleaf="Tleaf",
      PPFD="Qin", Rd="Rd"), fitmethod="default", Tcorrect=FALSE, fitTPU=FALSE,
      useRd=FALSE, Patm=100, alpha=0.24, theta=0.85, quiet=TRUE)
    p <- f$pars[c("Vcmax","Jmax","Rd"), "Estimate"]
    d <- f$df
    if (!identical(d$Ci_original, x$Ci) || !identical(d$Ameas, x$A) ||
        any(!is.finite(c(p,d$Amodel)))) stop("Invalid estimates or unmatched fitted rows")
    x$A_predicted <- d$Amodel
    x$residual <- x$A - x$A_predicted
    row[names(p)] <- as.list(p)
    row$RMSE <- sqrt(mean(x$residual^2))
    row$n_used <- nrow(x)
    row$status <- "success"
    x
  }, warning=function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  }), error=function(e) e)
  if (inherits(result,"error")) row$error <- conditionMessage(result) else points <- result
  row$warnings <- paste(unique(warnings), collapse=" | ")
  list(row=row, points=points)
}

topic <- "F1A1Q4S5B1F4L"
post_json <- function(body) {
  h <- curl::new_handle(postfields=as.character(body), timeout=15, followlocation=FALSE)
  curl::handle_setheaders(h, "Content-Type"="application/json")
  curl::curl_fetch_memory("https://ntfy.sh/", handle=h)
}

notify <- function(s, good, post=post_json, demo=FALSE) {
  msg <- sprintf("A-Ci %s. Successful: %d. Failed: %d.", s$analysis,s$successful,s$failed)
  if (nrow(good)) msg <- paste(msg, sprintf(
    "Medians at measurement temperature: Vcmax %.2f µmol CO2 m⁻² s⁻¹, Jmax %.2f µmol electrons m⁻² s⁻¹.",
    median(good$Vcmax), median(good$Jmax)))
  body <- jsonlite::toJSON(list(topic=topic, title=if (demo) "A-Ci demo" else "A-Ci fit",
                                message=msg), auto_unbox=TRUE)
  tryCatch({
    r <- post(body)
    if (r$status_code != 200) return(list(status="http_error", http=r$status_code))
    a <- jsonlite::fromJSON(rawToChar(r$content))
    if (!identical(a$event,"message") || !identical(a$topic,topic) ||
        !is.character(a$id) || length(a$id)!=1 || !nzchar(a$id))
      return(list(status="invalid_response"))
    list(status="accepted", message_id=a$id, delivery="unconfirmed")
  }, error=function(e) list(status=if (grepl("timeout|timed out",conditionMessage(e),TRUE))
    "timeout" else "request_or_response_error"))
}

main <- function(args=commandArgs(TRUE), post=post_json) {
  if ("--help" %in% args) {cat(usage,"\n"); return(0L)}
  missing_packages <- function() {
    pkgs <- c("plantecophys","jsonlite","curl")
    pkgs[!vapply(pkgs,requireNamespace,logical(1),quietly=TRUE)]
  }
  install <- identical(args,"--install-deps")
  if (install && length(missing_packages()))
    install.packages(missing_packages(), repos="https://cloud.r-project.org")
  if (length(missing_packages())) stop("Missing ", paste(missing_packages(),collapse=", "),
    ". Run Rscript scripts/fit_aci.R --install-deps")
  if (install) return(0L)
  local_only <- "--local-only" %in% args
  share <- "--publish-to-ntfy" %in% args
  if (local_only && share) stop(usage)
  args <- args[!args %in% c("--local-only","--publish-to-ntfy")]
  opts <- list("--input"=NULL,"--out-dir"=NULL)
  while (length(args)) {
    if (length(args)<2 || !args[1] %in% names(opts) || !is.null(opts[[args[1]]]) ||
        !nzchar(args[2]) || startsWith(args[2],"--")) stop(usage)
    opts[[args[1]]] <- args[2]
    args <- args[-(1:2)]
  }
  demo <- is.null(opts[["--input"]])
  input <- if (demo) "data/example_aci_li6800.csv" else opts[["--input"]]
  out <- opts[["--out-dir"]]
  if (is.null(out)) out <- if (demo) "results/demo" else "results"
  # Read the same snapshot that was checked, even if the source changes.
  if (demo) {
    snapshot <- tempfile()
    on.exit(unlink(snapshot), add=TRUE)
    if (!file.copy(input,snapshot)) stop("Cannot read example CSV")
    input <- snapshot
    if (!local_only && (!("sha256sum" %in% getNamespaceExports("tools")) ||
        !isTRUE(unname(tools::sha256sum(input)) ==
          "3565a6865cdff7c9a96b88acb67b9f2fe90bcffad7c6645a7744ef25220f2b23"))) {
      warning("Unverified example. Running locally only.")
      local_only <- TRUE
    }
  }
  send <- !local_only && (demo || share)
  if (send) message("Publishing the summary to the public ntfy.sh topic F1A1Q4S5B1F4L. Use --local-only to disable.")
  fields <- c("curve_id","point_index","A","Ci","Ca","Tleaf","Qin")
  x <- read.csv(input, colClasses="character", check.names=FALSE, strip.white=TRUE,
                row.names=NULL, na.strings=NULL)
  if (!nrow(x) || anyDuplicated(names(x)) || !all(fields %in% names(x)) ||
      any(!nzchar(trimws(x$curve_id)))) stop("Require nonempty curve IDs and fields: ",
                                            paste(fields,collapse=", "))
  fits <- lapply(split(x[fields], x$curve_id),fit_curve)
  params <- do.call(rbind,lapply(fits, '[[', "row"))
  points <- do.call(rbind,lapply(fits, '[[', "points"))
  if (is.null(points)) points <- data.frame(x[FALSE,fields],A_predicted=numeric(),residual=numeric())
  good <- params[params$status=="success",]
  failed <- nrow(params)-nrow(good)
  dir.create(out,recursive=TRUE,showWarnings=FALSE)
  paths <- list(parameters=file.path(out,"fit_parameters.csv"),
                points=file.path(out,"fitted_points.csv"), summary=file.path(out,"run_summary.json"))
  write.csv(params, paths$parameters,row.names=FALSE)
  write.csv(points, paths$points,row.names=FALSE)
  s <- list(total=nrow(params),successful=nrow(good),failed=failed,paths=paths,
    analysis=if (!nrow(good)) "failed" else if (failed) "partial" else "success",
    notification=list(status=if (send) "pending" else "disabled"))
  save_summary <- function() jsonlite::write_json(s, paths$summary, pretty=TRUE, auto_unbox=TRUE)
  save_summary()
  if (send) {
    s$notification <- notify(s,good,post,demo)
    save_summary()
  }
  message(s$analysis, " | failed curves: ",failed," | notification: ",s$notification$status)
  if (!nrow(good)) 1L else if (failed || (send && s$notification$status!="accepted")) 2L else 0L
}
if (sys.nframe()==0) quit(status=main())
