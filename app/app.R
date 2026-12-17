library(shiny)

source("simulacion.R", encoding = "UTF-8")

parametros_locales  <- read.csv("parametros_locales.csv", encoding = "UTF-8")
factores_conversion <- read.csv("factores_conversion.csv")

ui <- fluidPage(
  titlePanel("Calculadora de Remoción: Zona Central"),
  sidebarLayout(
    sidebarPanel(
      h4("1. Especie"),
      selectInput("especie", "Especie capturada:",
                  choices = c("Aguja Azul (BUM)"   = "BUM",
                              "Aguja Blanca (WHM)" = "WHM",
                              "Pez Vela (SFA)"     = "SFA",
                              "Atún Listado (SKJ)" = "SKJ")),

      numericInput("kilos_totales", "Masa total desembarcada (kg):",
                   value = 1000, min = 1),
      hr(),

      h4("2. Presentación comercial"),
      radioButtons("estado", "¿Cómo se registró el peso en muelle?",
                   choices = c("Individuo completo (peso vivo / RWT)"     = "RWT",
                               "Eviscerado con agallas y cabeza (GWT)"    = "GWT",
                               "Sin cabeza y sin vísceras (tronco / DWT)" = "DWT")),
      hr(),
      actionButton("calcular", "Calcular", class = "btn-primary")
    ),

    mainPanel(
      h3("Estimación de remoción"),
      verbatimTextOutput("resultados"),
      hr(),
      h4("Incertidumbre y calibración local"),
      verbatimTextOutput("diagnostico_local"),
      hr(),
      p(em("Herramienta de estimación de uso técnico. No es un producto oficial de ninguna institución."))
    )
  )
)

server <- function(input, output, session) {

  calculo <- eventReactive(input$calcular, {
    validate(
      need(is.numeric(input$kilos_totales) && !is.na(input$kilos_totales),
           "Ingrese la masa desembarcada en kg."),
      need(input$kilos_totales > 0, "La masa desembarcada debe ser mayor que 0 kg.")
    )

    sp <- parametros_locales[parametros_locales$codigo_iccat == input$especie, ]
    factor_conv <- factores_conversion[factores_conversion$codigo_iccat == input$especie,
                                       input$estado]
    biomasa_viva <- input$kilos_totales * factor_conv

    sim <- simular_remocion(biomasa_viva, sp$peso_medio, sp$se_peso, sp$p10, sp$p90)

    ic_inf <- sp$peso_medio - 1.96 * sp$se_peso
    ic_sup <- sp$peso_medio + 1.96 * sp$se_peso

    list(sp = sp, factor = factor_conv, biomasa = biomasa_viva, sim = sim,
         ic_inf = ic_inf, ic_sup = ic_sup)
  })

  output$resultados <- renderPrint({
    res <- calculo()
    cat(sprintf("Biomasa expandida a peso vivo (RWT):  %.2f kg\n", res$biomasa))
    cat("=========================================================\n")
    cat(sprintf("  NÚMERO ESTIMADO DE INDIVIDUOS:       %d peces\n", res$sim$n_central))
    cat("=========================================================\n")
    cat(sprintf("Rango probable (80%%):                 %d a %d peces\n",
                res$sim$r80[1], res$sim$r80[2]))
    cat(sprintf("Rango amplio (95%%):                   %d a %d peces\n",
                res$sim$r95[1], res$sim$r95[2]))
  })

  output$diagnostico_local <- renderPrint({
    res <- calculo()
    sp <- res$sp
    cat(sprintf("Muestra local calibrada:              %d individuos medidos\n", sp$n))
    cat(sprintf("Peso medio aplicado:                  %.2f kg (mediana: %.2f kg)\n",
                sp$peso_medio, sp$p50))
    cat(sprintf("Pesos individuales P10-P90:           %.1f a %.1f kg\n", sp$p10, sp$p90))
    cat(sprintf("Factor de conversión comercial:       %.2f (%s)\n", res$factor, input$estado))
    cat("---------------------------------------------------------\n")
    cat(sprintf("Error estándar del peso medio:        ±%.3f kg\n", sp$se_peso))
    cat(sprintf("IC 95%% del peso medio:                [%.2f - %.2f kg]\n", res$ic_inf, res$ic_sup))
    cat(sprintf("Método de los rangos:                 %s\n", res$sim$metodo))
    cat("Los rangos combinan la variación de tallas entre peces y la\n")
    cat("incertidumbre del peso medio calibrado.\n")
  })
}

shinyApp(ui, server)
