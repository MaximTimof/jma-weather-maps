library(httr)
library(stringr)

ua <- "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36"
base_url <- "https://www.jma.go.jp/bosai/weather_map/data/png/"

# Исправленная таблица: код + фактический размер + формат + частота
map_codes <- data.frame(
  code = c("JCIasas", "JCIspas", "JCIauas85", "JCIauas50", "JCIauas70",
           "JCIfeas50", "JCIauxfe5078", "JCIauxft8520",
           "JCIfixas504", "JCIfixas507", "JCIfixas787",
           "JCIaupq35"),
  size = c("600x512", "600x581", "2160x1728", "2160x1728", "2160x1728",
           "2160x1728", "1175x1728", "1728x2160",
           "2160x1728", "2160x1728", "2160x1728",
           NA),
  ext  = c(rep("png", 11), "pdf"),
  freq = c(4, 7, 2, 2, 2, 1, 2, 2, 2, 2, 1, 2),
  stringsAsFactors = FALSE
)

now_utc <- as.POSIXct(format(Sys.time(), tz = "UTC"), tz = "UTC")
papka <- "maps_archive/"
t <- format(now_utc, "%Y-%m-%d")
file_path <- file.path(papka, t)
dir.create(file_path, recursive = TRUE, showWarnings = FALSE)

log_file <- file.path(file_path, "download_log.txt")
cat("Start:", format(now_utc), "\n", file = log_file, append = TRUE)

downloaded <- 0

for (i in seq_len(nrow(map_codes))) {
  code <- map_codes$code[i]
  size <- map_codes$size[i]
  ext  <- map_codes$ext[i]
  freq <- map_codes$freq[i]

  interval_sec <- (24 / freq) * 3600
  times <- seq(now_utc - 24*3600, now_utc - 3600, by = interval_sec)

  for (vt in times) {
    gen_time <- vt + 9000

    if (ext == "png") {
      fname <- paste0(
        "Z__C_RJTD_", format(gen_time, "%Y%m%d%H%M%S"),
        "_MET_CHT_", code, "_JCP", size, "_JRcolor_Tjmahp_image.png"
      )
    } else {
      fname <- paste0(
        "Z__C_RJTD_", format(gen_time, "%Y%m%d%H%M%S"),
        "_MET_CHT_", code, "_image.pdf"
      )
    }

    url <- paste0(base_url, fname)
    dest <- file.path(file_path, fname)
    if (file.exists(dest)) next

    # HEAD-запрос с обработкой ошибок
    resp <- tryCatch(
      HEAD(url, user_agent(ua), timeout(15)),
      error = function(e) NULL
    )

    if (is.null(resp)) {
      cat("Network error:", fname, "\n", file = log_file, append = TRUE)
      next
    }

    if (status_code(resp) == 200) {
      cat("Found:", fname, "\n", file = log_file, append = TRUE)

      res <- tryCatch({
        download.file(url, dest, mode = "wb", quiet = TRUE)
        TRUE
      }, error = function(e) {
        cat("Error downloading", fname, ":", conditionMessage(e), "\n",
            file = log_file, append = TRUE)
        FALSE
      })

      if (res) {
        downloaded <- downloaded + 1
        Sys.sleep(0.5)
      }
    }
  }
}

cat("Total downloaded:", downloaded, "\n", file = log_file, append = TRUE)
print(paste("Скачано файлов:", downloaded))
