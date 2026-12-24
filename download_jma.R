library(httr)
library(jsonlite)

ua <- "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36"
base_url <- "https://www.jma.go.jp/bosai/weather_map/data/png/"
list_url <- "https://jma.go.jp"

# 1. Получаем актуальный список файлов с сервера JMA
resp_list <- GET(list_url, user_agent(ua), timeout(15))
if (status_code(resp_list) != 200) {
  stop("Не удалось получить list.json, код ответа: ", status_code(resp_list))
}

# Парсим JSON и вытаскиваем все имена файлов (.png и .pdf)
json_data <- fromJSON(content(resp_list, as = "text", encoding = "UTF-8"))
all_files <- unlist(json_data)
target_files <- unique(grep("\\.(png|pdf)$", all_files, value = TRUE))

# 2. Фильтруем только нужные коды карт
target_codes <- c("JCIasas", "JCIspas", "JCIauas85", "JCIauas50", "JCIauas70",
                  "JCIfeas50", "JCIauxfe5078", "JCIauxft8520",
                  "JCIfixas504", "JCIfixas507", "JCIfixas787", "JCIaupq35")
pattern <- paste(target_codes, collapse = "|")
files_to_download <- grep(pattern, target_files, value = TRUE)

# 3. Скачиваем через GET с тем же User-Agent
now_utc <- as.POSIXct(format(Sys.time(), tz = "UTC"), tz = "UTC")
file_path <- file.path("maps_archive", format(now_utc, "%Y-%m-%d"))
dir.create(file_path, recursive = TRUE, showWarnings = FALSE)

downloaded <- 0
for (fname in files_to_download) {
  dest <- file.path(file_path, fname)
  if (file.exists(dest)) next
  
  url <- paste0(base_url, fname)
  res <- tryCatch(
    GET(url, user_agent(ua), write_disk(dest, overwrite = TRUE), timeout(20)),
    error = function(e) NULL
  )
  
  if (!is.null(res) && status_code(res) == 200 && file.size(dest) > 0) {
    downloaded <- downloaded + 1
    Sys.sleep(0.3)
  } else {
    if (file.exists(dest)) unlink(dest) # удаляем пустой файл при ошибке
  }
}

print(paste("Скачано файлов:", downloaded))
