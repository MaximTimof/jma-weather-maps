library(httr)
library(stringr)

ua <- "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36"
base_url <- "https://www.jma.go.jp/bosai/weather_map/data/png/"

# Официальные коды карт JMA + размеры + формат + частота
map_codes <- data.frame(
  code = c("JCIasas", "JCIspas", "JCIauas85", "JCIauas50", "JCIauas70",
           "JCIfeas50", "JCIauxfe5078", "JCIauxft8520",
           "JCIfixas504", "JCIfixas507", "JCIfixas787",
           "JCIaupq35"),
  size = c("600x512", "600x581", "2160x1728", "2160x1728", "2160x1728",
           "2048x2507", "1175x1728", "1728x2160",
           "2160x1728", "2160x1728", "2160x1728",
           NA),
  ext  = c(rep("png", 11), "pdf"),
  freq = c(4, 7, 2, 2, 2, 1, 2, 2, 2, 2, 1, 2),
  stringsAsFactors = FALSE
)

now_utc <- as.POSIXct(format(Sys.time(), tz = "UTC"), tz = "UTC")
papka <- "maps_archive/"
t <- format(now_utc, format = "%Y-%m-%d")
file_path <- file.path(papka, t)
dir.create(file_path, recursive = TRUE, showWarnings = FALSE)

log_file <- file.path(file_path, "download_log.txt")
cat("Start:", format(now_utc, format = "%Y-%m-%d %H:%M:%S"), "\n",
    file = log_file, append = TRUE)

downloaded <- 0

# Возможные смещения времени генерации (в секундах): от 2ч20м до 2ч50м, шаг 5 минут
gen_offsets <- seq(2*3600 + 20*60, 2*3600 + 50*60, by = 300)

for (i in seq_len(nrow(map_codes))) {
  code <- map_codes$code[i]
  size <- map_codes$size[i]
  ext  <- map_codes$ext[i]
  freq <- map_codes$freq[i]

  interval_sec <- (24 / freq) * 3600
  times <- seq(now_utc - 24*3600, now_utc - 3600, by = interval_sec)

  for (vt in times) {
    valid_str <- format(vt, format = "%Y%m%d%H%M%S")

    # Перебор возможных значений времени генерации
    for (off in gen_offsets) {
      gen_time <- vt + off
      gen_str <- format(gen_time, format = "%Y%m%d%H%M%S")

      if (ext == "png") {
        fname <- paste0(
          gen_str, "_0_Z__C_010000_", valid_str,
          "_MET_CHT_", code, "_JCP", size, "_JRcolor_Tjmahp_image.png"
        )
      } else {
        fname <- paste0(
          gen_str, "_0_Z__C_010000_", valid_str,
          "_MET_CHT_", code, "_image.pdf"
        )
      }

      url <- paste0(base_url, fname)
      dest <- file.path(file_path, fname)
      if (file.exists(dest)) next

      resp <- tryCatch(
        HEAD(url, user_agent(ua), timeout(10)),
        error = function(e) NULL
      )

      if (is.null(resp)) next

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
          Sys.sleep(0.3)
        }
        break  # Найдено — выходим из цикла перебора времени генерации
      }
    }
  }
}

cat("Total downloaded:", downloaded, "\n", file = log_file, append = TRUE)
print(paste("Скачано файлов:", downloaded))
