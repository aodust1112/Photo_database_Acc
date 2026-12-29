#!/usr/bin/env Rscript
usage <- "Rscript scripts/fit_aci.R --install-deps | --input FILE --out-dir DIR [--notify]"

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

post_json <- function(body) {
  h <- curl::new_handle(postfields=as.character(body), timeout=15, followlocation=FALSE)
  curl::handle_setheaders(h, "Content-Type"="application/json")
  curl::curl_fetch_memory("https://www.pushplus.plus/send", handle=h)
}

notify <- function(s, good, post=post_json) {
  token <- trimws(Sys.getenv("PUSHPLUS_TOKEN"))
  if (!nzchar(token)) return(list(status="missing_token"))
  msg <- sprintf("A-Ci %s. Successful %d, failed %d.", s$analysis, s$successful, s$failed)
  if (nrow(good)) msg <- paste(msg, sprintf(
    "Medians at measurement temperature: Vcmax %.2f µmol CO2 m⁻² s⁻¹, Jmax %.2f µmol electrons m⁻² s⁻¹.",
    median(good$Vcmax), median(good$Jmax)))
  body <- jsonlite::toJSON(list(token=token, channel="wechat", template="txt",
    title="A-Ci fit summary", content=msg), auto_unbox=TRUE)
  tryCatch({
    r <- post(body)
    if (r$status_code < 200 || r$status_code >= 300)
      return(list(status="http_error", http=r$status_code))
    a <- jsonlite::fromJSON(rawToChar(r$content))
    if (!isTRUE(a$code == 200)) return(list(status="rejected"))
    id <- a$data
    if (is.list(id)) id <- id$messageId
    if (!is.atomic(id) || length(id)!=1 || grepl(token,id,fixed=TRUE)) id <- NULL
    list(status="accepted", message_id=id, delivery="unconfirmed")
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
  send <- "--notify" %in% args
  if (send) args <- args[-match("--notify",args)]
  if (length(args)!=4 || !setequal(args[c(1,3)],c("--input","--out-dir"))) stop(usage)
  input <- args[match("--input",args)+1]
  out <- args[match("--out-dir",args)+1]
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
    s$notification <- notify(s,good,post)
    save_summary()
  }
  message(s$analysis, " | failed curves: ",failed," | notification: ",s$notification$status)
  if (!nrow(good)) 1L else if (failed || (send && s$notification$status!="accepted")) 2L else 0L
}
if (sys.nframe()==0) quit(status=main())
