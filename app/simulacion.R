# Funciones de cálculo de la calculadora de remoción.
# Se separan de app.R para poder probarlas sin abrir la interfaz.

# Parámetros de la distribución lognormal del peso individual.
# sigma sale del rango P10-P90 observado; mu se ajusta para que el peso
# medio esperado coincida con el peso medio medido (el que usa la estimación central).
parametros_lognormal <- function(peso_medio, p10, p90) {
  z90 <- qnorm(0.90)
  sigma <- (log(p90) - log(p10)) / (2 * z90)
  mu <- log(peso_medio) - sigma^2 / 2
  list(mu = mu, sigma = sigma)
}

# Cuenta cuántos peces hacen falta para sumar la biomasa dada,
# tomando el total acumulado más cercano a esa biomasa.
contar_peces <- function(pesos, biomasa) {
  acumulado <- cumsum(pesos)
  k <- which(acumulado >= biomasa)[1]
  if (is.na(k)) return(NA_integer_)
  if (k > 1 && abs(acumulado[k - 1] - biomasa) < abs(acumulado[k] - biomasa)) k <- k - 1
  as.integer(k)
}

# Simula el número de peces en un desembarque de `biomasa` kg (peso vivo).
# Combina dos fuentes de incertidumbre:
#   1. variación de tallas entre peces del desembarque (distribución lognormal)
#   2. incertidumbre del peso medio calibrado (error estándar)
# Con desembarques grandes usa la aproximación normal para no simular miles de peces.
simular_remocion <- function(biomasa, peso_medio, se_peso, p10, p90,
                             replicas = 5000, semilla = 2026, umbral_aprox = 3000) {
  stopifnot(biomasa > 0, peso_medio > 0)
  ln <- parametros_lognormal(peso_medio, p10, p90)
  n_esperado <- biomasa / peso_medio

  if (n_esperado > umbral_aprox) {
    var_peso <- peso_medio^2 * (exp(ln$sigma^2) - 1)
    sd_n <- sqrt(biomasa * var_peso / peso_medio^3 + (biomasa * se_peso / peso_medio^2)^2)
    probs <- c(0.025, 0.10, 0.90, 0.975)
    q <- qnorm(probs, mean = n_esperado, sd = sd_n)
    metodo <- "aproximación normal"
  } else {
    set.seed(semilla)
    tamano <- ceiling(n_esperado * 1.5 + 20)
    conteos <- vapply(seq_len(replicas), function(i) {
      medio_r <- max(rnorm(1, peso_medio, se_peso), peso_medio * 0.1)
      mu_r <- log(medio_r) - ln$sigma^2 / 2
      pesos <- rlnorm(tamano, mu_r, ln$sigma)
      n <- contar_peces(pesos, biomasa)
      while (is.na(n)) {
        pesos <- c(pesos, rlnorm(tamano, mu_r, ln$sigma))
        n <- contar_peces(pesos, biomasa)
      }
      n
    }, integer(1))
    conteos <- pmax(conteos, 1L)
    q <- quantile(conteos, c(0.025, 0.10, 0.90, 0.975), names = FALSE, type = 7)
    metodo <- sprintf("simulación (%d réplicas)", replicas)
  }

  list(
    n_central = max(1L, as.integer(round(n_esperado))),
    r80 = c(max(1, floor(q[2])), ceiling(q[3])),
    r95 = c(max(1, floor(q[1])), ceiling(q[4])),
    sigma_log = ln$sigma,
    metodo = metodo
  )
}
