# Fishing Removal Calculator – Central Zone (Venezuela)

Interactive R/Shiny application that converts landed commercial biomass (kg) into an estimated number of individuals for four pelagic species caught in Venezuela's central zone, and estimates the length of a single fish from its weight:

- Blue marlin (BUM)
- Sailfish (SFA)
- White marlin (WHM)
- Skipjack tuna (SKJ)

**Live app:** https://e8jvsj-david-gomez.shinyapps.io/calculadora-remocion-zona-central/

## Why it exists

Landings are reported in kilograms, but management and stock-assessment work needs numbers of fish. Generic Atlantic-wide averages do not reflect local fish sizes, so this tool replaces them with a **biometric matrix calibrated on local measurements** (17,735 records, consolidated October 2024 – October 2026).

| Species | Records (n) | Mean weight (kg, RWT) | P10 – P90 (kg, RWT) |
|---|---|---|---|
| Blue marlin (BUM) | 789 | 84.64 | 45.6 – 144.0 |
| Sailfish (SFA) | 11,397 | 20.03 | 16.2 – 24.0 |
| White marlin (WHM) | 644 | 26.30 | 20.2 – 34.3 |
| Skipjack tuna (SKJ) | 4,905 | 6.25 | 3.3 – 9.8 |

## What it does

- Takes landed weight (kg) per species and returns the estimated number of individuals.
- Handles presentation conversions between round weight (RWT), gutted weight (GWT) and dressed weight (DWT), with species-specific conversion factors (SKJ: 1.09 / 1.25; billfishes: 1.12 / 1.20).
- Reports uncertainty three ways:
  - **95% interval for the specific landing**, which accounts for the weight variation between individual fish (main result).
  - **Biological range (P10–P90)**, the number of fish if the catch were dominated by large or small individuals.
  - **95% confidence interval of the mean** (mean ± 1.96 × SE), which only reflects the precision of the calibrated mean weight.
- Estimates fish length (LJFL for billfishes, FL for skipjack) from the weight of one individual, with a 95% prediction interval and a warning when the weight is outside the sampled range.

## Method

1. Calibrate species-level biometric parameters from the local measurement database. Billfish weights were recorded as dressed (DWT) and skipjack as gutted, so all parameters were converted to round weight (×1.20 and ×1.09).
2. Convert landed weight to round weight using the presentation factors.
3. Divide by the calibrated mean individual weight to estimate the number of fish.
4. Interval for the landing: N ± 1.96 × √(N·CV² + (N·SE/mean)²), where CV is the coefficient of variation of individual weight (SD = SE × √n).
5. Length from weight: local log-log regression ln(L) = ln(a) + b·ln(W), with retransformation bias correction and a 95% prediction interval.

## Run locally

```r
install.packages("shiny")
shiny::runApp("app")                              # folder containing app.R
```

## Data

The app embeds only **aggregate calibration statistics** per species (sample size, mean weight, standard error, P10, P50 and P90, and the length–weight regression coefficients). The raw individual measurements are not included in this repository.

## Project structure

```
app/
  app.R         # complete Shiny app (UI + server)
README.md
```

## Roadmap

Recalibration of blue marlin and white marlin parameters as new measurements are collected.

## Author

David Alexander Gómez Segredo – Fisheries data analyst, Venezuela.
Contact: mathias110390@gmail.com
