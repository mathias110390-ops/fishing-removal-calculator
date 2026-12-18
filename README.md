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
- Reports two ranges for the number of fish in that specific landing: a likely range (80%) and a wide range (95%). Both combine the weight variation between individual fish and the uncertainty of the calibrated mean weight.
- Also shows the 95% confidence interval of the mean weight (mean ± 1.96 × SE), which only reflects the precision of the calibration.
- Estimates fish length (LJFL for billfishes, FL for skipjack) from the weight of one individual, with a 95% prediction interval and a warning when the weight is outside the sampled range.

## Method

1. Calibrate species-level biometric parameters from the local measurement database. Billfish weights were recorded as dressed (DWT) and skipjack as gutted, so all parameters were converted to round weight (×1.20 and ×1.09).
2. Convert landed weight to round weight using the presentation factors.
3. Divide by the calibrated mean individual weight to estimate the number of fish.
4. Ranges for the landing. Individual round weight is modelled as lognormal: its spread comes from the observed P10 and P90, and its location is set so that the expected weight equals the calibrated mean. For each of 5,000 replicates the app draws a mean weight from N(mean, SE) and then draws fish until their total weight reaches the landed round weight. The 10th–90th and 2.5th–97.5th percentiles of the fish counts give the 80% and 95% ranges. Above about 3,000 fish it uses the normal approximation Var(N) ≈ B·σ²/μ³ + (B·SE/μ²)², which gives practically the same result in much less time.

   The earlier version also showed a "biological range" (landed weight divided by P90 and by P10). That range assumed every fish in the landing was as large, or as small, as the 90th or 10th percentile fish, which made it far too wide, so it was removed. For 1,000 kg of skipjack it gave 102 to 304 fish; the 80% range is now 153 to 168.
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
  app.R           # Shiny app (UI + server) and calibration parameters
  simulacion.R    # landing ranges (simulation and normal approximation)
R/
  calibrar_parametros.R   # computes the calibration table from individual measurements
data/
  ejemplo_mediciones_sinteticas.csv   # MADE-UP measurements to test the script
README.md
```

## Reproducing the calibration

`R/calibrar_parametros.R` takes a CSV with one row per measured fish (`codigo_iccat`, `peso_kg` in round weight) and returns n, mean, SE, P10, P50 and P90 per species. The real measurements are not public. The file in `data/` was generated at random with sample sizes and spreads similar to the real ones, only so the script can be tried:

```sh
Rscript R/calibrar_parametros.R data/ejemplo_mediciones_sinteticas.csv
```

## Roadmap

Recalibration of blue marlin and white marlin parameters as new measurements are collected.

## Author

David Alexander Gómez Segredo – Fisheries data analyst, Venezuela.
Contact: mathias110390@gmail.com

This is a personal technical tool, not an official product of any institution.

## License

Code released under the MIT License (see LICENSE).
