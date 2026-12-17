# Calcula los parámetros de calibración que usa la app (app/parametros_locales.csv)
# a partir de una tabla de mediciones individuales.
#
# Entrada: CSV con una fila por pez medido y, al menos, las columnas
#   codigo_iccat  código de especie ICCAT (BUM, SFA, WHM, SKJ)
#   peso_kg       peso vivo individual (RWT) en kg
#
# Las mediciones reales no se publican. Para probar el script se incluye
# data/ejemplo_mediciones_sinteticas.csv, con pesos inventados (ver más abajo).
#
# Uso:
#   Rscript R/calibrar_parametros.R data/ejemplo_mediciones_sinteticas.csv salida.csv

calibrar <- function(mediciones) {
  stopifnot(all(c("codigo_iccat", "peso_kg") %in% names(mediciones)))
  mediciones <- mediciones[is.finite(mediciones$peso_kg) & mediciones$peso_kg > 0, ]
  grupos <- split(mediciones$peso_kg, mediciones$codigo_iccat)
  filas <- lapply(names(grupos), function(sp) {
    w <- grupos[[sp]]
    q <- quantile(w, c(0.10, 0.50, 0.90), names = FALSE)
    data.frame(codigo_iccat = sp,
               n = length(w),
               peso_medio = round(mean(w), 3),
               se_peso = round(sd(w) / sqrt(length(w)), 4),
               p10 = round(q[1], 2), p50 = round(q[2], 2), p90 = round(q[3], 2))
  })
  do.call(rbind, filas)
}

# Genera un conjunto de mediciones SINTÉTICAS con tamaños de muestra y
# rangos parecidos a los de la calibración real. Sirve solo para probar el script.
generar_ejemplo <- function(semilla = 2026) {
  set.seed(semilla)
  especies <- data.frame(codigo_iccat = c("BUM", "SFA", "WHM", "SKJ"),
                         n = c(789, 11397, 644, 4905),
                         mediana = c(72.0, 19.6, 25.2, 5.9),
                         sigma = c(0.45, 0.15, 0.21, 0.42))
  do.call(rbind, lapply(seq_len(nrow(especies)), function(i) {
    e <- especies[i, ]
    data.frame(codigo_iccat = e$codigo_iccat,
               peso_kg = round(rlnorm(e$n, log(e$mediana), e$sigma), 1))
  }))
}

if (sys.nframe() == 0) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) >= 1 && args[1] == "--generar-ejemplo") {
    write.csv(generar_ejemplo(), "data/ejemplo_mediciones_sinteticas.csv", row.names = FALSE)
    message("Escrito data/ejemplo_mediciones_sinteticas.csv")
  } else {
    entrada <- if (length(args) >= 1) args[1] else "data/ejemplo_mediciones_sinteticas.csv"
    resultado <- calibrar(read.csv(entrada))
    if (length(args) >= 2) {
      write.csv(resultado, args[2], row.names = FALSE)
      message("Escrito ", args[2])
    } else {
      print(resultado, row.names = FALSE)
    }
  }
}
