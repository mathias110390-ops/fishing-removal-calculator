library(shiny)

# MATRIZ EMPÍRICA CALIBRADA - Zona Central
# Base: consolidado oct-2024 a oct-2026 (registros depurados por especie).
# IMPORTANTE: la talla (LJFL / FL) se midió en el ejemplar completo, pero el peso:
#   - picudos (BUM, WHM, SFA): sin cabeza y sin vísceras (tronco, DWT)
#   - listado (SKJ): solo eviscerado, con cabeza
# Todos los pesos de esta tabla ya están convertidos a PESO VIVO (RWT):
#   picudos = peso registrado x 1.20 ; listado = peso registrado x 1.09
parametros_locales <- data.frame(
  codigo       = c("BUM", "SFA", "WHM", "SKJ"),
  nombre       = c("Aguja Azul", "Pez Vela", "Aguja Blanca", "Atún Listado"),
  n            = c(789, 11397, 644, 4905),
  peso_medio   = c(84.64, 20.03, 26.30, 6.25),   # kg RWT
  se_peso      = c(1.672, 0.037, 0.224, 0.037),  # kg RWT
  p10          = c(45.6, 16.2, 20.2, 3.3),       # kg RWT
  p50          = c(72.0, 19.6, 25.2, 5.9),       # kg RWT
  p90          = c(144.0, 24.0, 34.3, 9.8)       # kg RWT
)
# Desviación estándar individual (kg RWT), derivada de SE = DE / sqrt(n)
parametros_locales$de_peso <- parametros_locales$se_peso * sqrt(parametros_locales$n)

# RELACIÓN PESO -> TALLA (ajuste local, misma base depurada)
# ln(Talla) = ln_a + b * ln(Peso registrado); talla del ejemplar completo
# (LJFL en picudos, FL en listado); peso en la presentación de la muestra.
relacion_talla <- data.frame(
  codigo    = c("BUM", "SFA", "WHM", "SKJ"),
  medida    = c("LJFL", "LJFL", "LJFL", "FL"),
  ln_a      = c(4.14412, 4.41613, 4.37781, 3.74243),
  b         = c(0.28293, 0.24324, 0.23584, 0.28626),
  sigma     = c(0.03373, 0.02520, 0.03197, 0.04128),
  n         = c(786, 11344, 639, 4798),
  xbar      = c(4.13917, 2.80083, 3.06582, 1.65983),
  sxx       = c(171.4671, 302.6700, 27.4685, 868.1874),
  w_min     = c(22.9, 11.0, 13.0, 2.0),    # kg registrados (percentil 1)
  w_max     = c(234.7, 25.0, 35.0, 12.1),  # kg registrados (percentil 99)
  f_muestra = c(1.20, 1.20, 1.20, 1.09)    # presentación en que se pesó la muestra
)

factor_presentacion <- function(especie, estado) {
  if (especie == "SKJ") {
    switch(estado, "RWT" = 1.00, "GWT" = 1.09, "DWT" = 1.25)
  } else {
    switch(estado, "RWT" = 1.00, "GWT" = 1.12, "DWT" = 1.20)
  }
}

# Peso individual sugerido: mediana (P50) llevada a la presentación seleccionada
peso_sugerido <- function(especie, estado) {
  p50 <- parametros_locales$p50[parametros_locales$codigo == especie]
  round(p50 / factor_presentacion(especie, estado), 1)
}

ui <- fluidPage(
  titlePanel("Calculadora de Remoción: Zona Central"),
  sidebarLayout(
    sidebarPanel(
      h4("1. Selección de Recurso"),
      selectInput("especie", "Especie Capturada:",
                  choices = c("Aguja Azul (BUM)"   = "BUM",
                              "Aguja Blanca (WHM)" = "WHM",
                              "Pez Vela (SFA)"     = "SFA",
                              "Atún Listado (SKJ)" = "SKJ")),
      numericInput("kilos_totales", "Masa Total Desembarcada (kg):",
                   value = 1000, min = 1),
      hr(),
      h4("2. Estado de Presentación Comercial"),
      radioButtons("estado", "Seleccione cómo se registró el peso en muelle:",
                   choices = c("Individuo Completo (Peso Vivo / RWT)"     = "RWT",
                               "Eviscerado con agallas/cabeza (GWT)"      = "GWT",
                               "Sin cabeza y sin vísceras (Tronco / DWT)" = "DWT")),
      hr(),
      actionButton("calcular", "Ejecutar Estimación", class = "btn-primary"),
      hr(),
      h4("3. Talla a partir del Peso Individual"),
      numericInput("peso_individual", "Peso de un ejemplar (kg):",
                   value = peso_sugerido("BUM", "RWT"), min = 0.1),
      actionButton("calcular_talla", "Estimar Talla", class = "btn-primary")
    ),
    mainPanel(
      h3("Dictamen Técnico Oficial"),
      verbatimTextOutput("resultados"),
      hr(),
      h4("Diagnóstico de Incertidumbre y Calibración Regional"),
      verbatimTextOutput("diagnostico_local"),
      hr(),
      h4("Talla Estimada del Ejemplar"),
      verbatimTextOutput("talla")
    )
  )
)

server <- function(input, output, session) {

  # Al cambiar de especie, proponer un peso individual típico de esa especie
  observeEvent(input$especie, {
    updateNumericInput(session, "peso_individual",
                       value = peso_sugerido(input$especie, input$estado))
  }, ignoreInit = TRUE)

  calculo <- eventReactive(input$calcular, {
    validate(need(isTruthy(input$kilos_totales) && input$kilos_totales > 0,
                  "Ingrese una masa desembarcada mayor que 0 kg."))

    sp <- parametros_locales[parametros_locales$codigo == input$especie, ]
    factor_conv <- factor_presentacion(input$especie, input$estado)

    # Kilos desembarcados -> peso vivo. Los parámetros también están en peso vivo,
    # así que numerador y denominador quedan en la misma escala.
    biomasa_viva <- input$kilos_totales * factor_conv

    n_estimado     <- biomasa_viva / sp$peso_medio
    n_min_cardumen <- biomasa_viva / sp$p90
    n_max_cardumen <- biomasa_viva / sp$p10

    # IC 95% de la media: solo incertidumbre del peso medio estimado
    ic_inf_pob <- sp$peso_medio - 1.96 * sp$se_peso
    ic_sup_pob <- sp$peso_medio + 1.96 * sp$se_peso
    n_pob_min  <- biomasa_viva / ic_sup_pob
    n_pob_max  <- biomasa_viva / ic_inf_pob

    # Intervalo 95% para ESTE desembarque: añade la variación de peso entre
    # los ejemplares capturados. Aproximación: Var(N) ~ N * (DE/media)^2
    cv_ind   <- sp$de_peso / sp$peso_medio
    se_n     <- sqrt(n_estimado * cv_ind^2 + (n_estimado * sp$se_peso / sp$peso_medio)^2)
    n_des_min <- max(0, n_estimado - 1.96 * se_n)
    n_des_max <- n_estimado + 1.96 * se_n

    list(
      especie   = input$especie,
      estado    = input$estado,
      kilos     = input$kilos_totales,
      n         = round(n_estimado),
      n_min_c   = floor(n_min_cardumen),
      n_max_c   = ceiling(n_max_cardumen),
      n_pob_min = floor(n_pob_min),
      n_pob_max = ceiling(n_pob_max),
      n_des_min = floor(n_des_min),
      n_des_max = ceiling(n_des_max),
      p_medio   = sp$peso_medio,
      p10       = sp$p10,
      p50       = sp$p50,
      p90       = sp$p90,
      se        = sp$se_peso,
      ic_inf    = ic_inf_pob,
      ic_sup    = ic_sup_pob,
      factor    = factor_conv,
      biomasa   = biomasa_viva,
      muestras  = sp$n
    )
  })

  output$resultados <- renderPrint({
    res <- calculo()
    cat(sprintf("Especie / presentación:               %s / %s\n", res$especie, res$estado))
    cat(sprintf("Masa desembarcada:                    %.2f kg (%s)\n", res$kilos, res$estado))
    cat(sprintf("Biomasa Expandida a Vivo (RWT):       %.2f kg\n", res$biomasa))
    cat("=========================================================\n")
    cat(sprintf("  NÚMERO ESTIMADO DE INDIVIDUOS:       %d peces\n", res$n))
    cat("=========================================================\n")
    cat(sprintf("Intervalo 95%% para este desembarque:  %d a %d peces\n",
                res$n_des_min, res$n_des_max))
    cat("Rango Biológico del Cardumen (Intervalo P10 - P90):\n")
    cat(sprintf("Entre %d y %d individuos (según predominio de tallas)\n",
                res$n_min_c, res$n_max_c))
    if (res$n < 30) {
      cat("\nNOTA: con pocos ejemplares, el número real puede variar bastante\n")
      cat("según el tamaño de los peces de este desembarque en particular.\n")
    }
  })

  output$diagnostico_local <- renderPrint({
    res <- calculo()
    cat(sprintf("Muestra local calibrada:              %d individuos medidos\n", res$muestras))
    cat(sprintf("Peso medio aplicado (peso vivo):      %.2f kg (P50 Mediana: %.2f kg)\n",
                res$p_medio, res$p50))
    cat(sprintf("Percentiles P10 / P90 (peso vivo):    %.1f kg / %.1f kg\n", res$p10, res$p90))
    cat(sprintf("Factor de conversión comercial:       %.2f (%s)\n", res$factor, res$estado))
    cat("---------------------------------------------------------\n")
    cat("Precisión del Estimador (Zona Central):\n")
    cat(sprintf("Error Estándar (SE):                  ±%.3f kg\n", res$se))
    cat(sprintf("IC 95%% de la Media Poblacional:       [%.2f kg - %.2f kg]\n", res$ic_inf, res$ic_sup))
    cat(sprintf("Remoción esperada bajo IC 95%%:        %d a %d peces\n", res$n_pob_min, res$n_pob_max))
    cat("(Este intervalo solo refleja la precisión del peso medio; el\n")
    cat(" intervalo para el desembarque concreto está en el dictamen.)\n")
  })

  # --- Talla a partir del peso individual ---
  talla_calc <- eventReactive(input$calcular_talla, {
    validate(need(isTruthy(input$peso_individual) && input$peso_individual > 0,
                  "Ingrese un peso de ejemplar mayor que 0 kg."))

    rt <- relacion_talla[relacion_talla$codigo == input$especie, ]
    f_ingreso <- factor_presentacion(input$especie, input$estado)

    # Llevar el peso ingresado a la presentación en que se pesó la muestra
    peso_muestra <- input$peso_individual * f_ingreso / rt$f_muestra
    x0 <- log(peso_muestra)

    ln_talla <- rt$ln_a + rt$b * x0
    talla    <- exp(ln_talla + rt$sigma^2 / 2)   # corrección por retransformación

    # Intervalo de predicción 95% para un ejemplar individual
    se_pred <- rt$sigma * sqrt(1 + 1 / rt$n + (x0 - rt$xbar)^2 / rt$sxx)
    list(
      especie = input$especie,
      estado  = input$estado,
      peso_in = input$peso_individual,
      talla   = talla,
      inf     = exp(ln_talla - 1.96 * se_pred),
      sup     = exp(ln_talla + 1.96 * se_pred),
      medida  = rt$medida,
      peso_m  = peso_muestra,
      peso_v  = input$peso_individual * f_ingreso,
      fuera   = peso_muestra < rt$w_min || peso_muestra > rt$w_max,
      w_min   = rt$w_min,
      w_max   = rt$w_max,
      n       = rt$n
    )
  })

  output$talla <- renderPrint({
    t <- talla_calc()
    cat(sprintf("Especie:                              %s\n", t$especie))
    cat(sprintf("Peso ingresado:                       %.2f kg (%s)\n", t$peso_in, t$estado))
    cat(sprintf("Equivalente en peso vivo (RWT):       %.2f kg\n", t$peso_v))
    cat("=========================================================\n")
    cat(sprintf("  TALLA ESTIMADA (%s):               %.0f cm\n", t$medida, t$talla))
    cat("=========================================================\n")
    cat(sprintf("Intervalo de predicción 95%%:          %.0f a %.0f cm\n", t$inf, t$sup))
    cat(sprintf("Relación peso-talla local:            %d ejemplares medidos\n", t$n))
    if (t$fuera) {
      cat("\nADVERTENCIA: el peso está fuera del rango observado en la muestra\n")
      cat(sprintf("(%.1f a %.1f kg en la presentación de la muestra). La talla es una\n", t$w_min, t$w_max))
      cat("extrapolación y puede ser poco confiable.\n")
    }
  })
}

shinyApp(ui, server)
