library(httr)
library(jsonlite)

ua <- "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36"

now_utc <- as.POSIXct(format(Sys.time(), tz = "UTC"), tz = "UTC")
date_folder <- format(now_utc, "%Y-%m-%d")
file_path <- file.path("maps_archive", date_folder)
dir.create(file_path, recursive = TRUE, showWarnings = FALSE)

log_file <- file.path(file_path, "download_log.txt")
cat("Start:", format(now_utc, "%Y-%m-%d %H:%M:%S"), "\n", file = log_file, append = TRUE)

downloaded <- 0

# --- ЧАСТЬ 1: Приземные карты (JCIasas, JCIspas) из list.json ---
list_url <- paste0("https://jma.go.jp", "/bosai/weather_map/data/list.json")
png_base <- paste0("https://jma.go.jp", "/bosai/weather_map/data/png/")

resp <- tryCatch(GET(list_url, user_agent(ua), timeout(15)), error = function(e) NULL)
if (!is.null(resp) && status_code(resp) == 200) {
  json_data <- fromJSON(content(resp, as = "text", encoding = "UTF-8"))
  surface_files <- unique(c(unlist(json_data$near), unlist(json_data$asia)))
  surface_files <- grep("JCI(asas|spas)", surface_files, value = TRUE)

  for (fname in surface_files) {
    dest <- file.path(file_path, fname)
    if (file.exists(dest) && file.size(dest) > 0) next

    res <- tryCatch(
      GET(paste0(png_base, fname), user_agent(ua), write_disk(dest, overwrite = TRUE), timeout(20)),
      error = function(e) NULL
    )
    if (!is.null(res) && status_code(res) == 200 && file.size(dest) > 0) {
      downloaded <- downloaded + 1
      cat("Downloaded PNG:", fname, "\n", file = log_file, append = TRUE)
      Sys.sleep(0.2)
    } else if (file.exists(dest)) {
      unlink(dest)
    }
  }
}

# --- ЧАСТЬ 2: Высотные и прогностические карты (PDF с numericmap) ---
nwp_base <- paste0("https://jma.go.jp", "/bosai/numericmap/data/nwpmap/")

nwp_files <- c(
  "feas50_00.pdf", "feas50_12.pdf",
  "aupq35_00.pdf", "aupq35_12.pdf",
  "fxfe502_00.pdf", "fxfe502_12.pdf",
  "fxfe504_00.pdf", "fxfe504_12.pdf",
  "fxfe507_00.pdf", "fxfe507_12.pdf",
  "fxfe5782_00.pdf", "fxfe5782_12.pdf",
  "fxfe5784_00.pdf", "fxfe5784_12.pdf",
  "fxfe577_00.pdf", "fxfe577_12.pdf",
  "feas502.pdf", "feas504.pdf", "feas507.pdf",
  "fupa252_00.pdf", "fupa252_12.pdf",
  "fupa302_00.pdf", "fupa302_12.pdf",
  "fupa502_00.pdf", "fupa502_12.pdf"
)

for (pdf_name in nwp_files) {
  dest_name <- paste0(format(now_utc, "%Y%m%d"), "_", pdf_name)
  dest <- file.path(file_path, dest_name)
  if (file.exists(dest) && file.size(dest) > 0) next

  res <- tryCatch(
    GET(paste0(nwp_base, pdf_name), user_agent(ua), write_disk(dest, overwrite = TRUE), timeout(20)),
    error = function(e) NULL
  )
  if (!is.null(res) && status_code(res) == 200 && file.size(dest) > 0) {
    downloaded <- downloaded + 1
    cat("Downloaded PDF:", dest_name, "\n", file = log_file, append = TRUE)
    Sys.sleep(0.2)
  } else {
    if (file.exists(dest)) unlink(dest)
    cat("Not found / skipped:", pdf_name, "\n", file = log_file, append = TRUE)
  }
}

cat("Total downloaded:", downloaded, "\n", file = log_file, append = TRUE)
print(paste("Скачано файлов:", downloaded))
