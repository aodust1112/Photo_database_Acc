source("scripts/fit_aci.R")
calls <- 0
mock <- function(body) {
  calls <<- calls+1
  b <- jsonlite::fromJSON(body)
  stopifnot(b$topic=="F1A1Q4S5B1F4L", length(b)==3, !grepl("SYN|csv|/",b$message))
  list(status_code=200,content=charToRaw('{"event":"message","topic":"F1A1Q4S5B1F4L","id":"mock"}'))
}
out <- tempfile()
args <- c("--out-dir",out)
stopifnot(main(args,mock)==0,calls==1)
s <- jsonlite::read_json(file.path(out,"run_summary.json"))
stopifnot(s$successful==20,s$notification$message_id=="mock")
file <- tempfile()
write.csv(head(read.csv("data/example_aci_li6800.csv"),13),file,row.names=FALSE)
args <- c(args,"--input",file)
stopifnot(main(args,mock)==0,calls==1,main(c(args,"--publish-to-ntfy"),mock)==0,calls==2,
 notify(s,data.frame(),function(b)list(status_code=429))$status=="http_error",
 notify(s,data.frame(),function(b)stop("timeout"))$status=="timeout")
