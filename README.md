# Fishing Removal Calculator – Central Zone (Venezuela)

R/Shiny app that converts landed commercial biomass (kg) into an estimated number of fish for four pelagic species caught in Venezuela's central zone:

- Blue marlin (BUM)
- Sailfish (SFA)
- White marlin (WHM)
- Skipjack tuna (SKJ)

Live app: https://e8jvsj-david-gomez.shinyapps.io/calculadora-remocion-zona-central/

## Why it exists

Landings are reported in kilograms, but management and stock assessment work needs numbers of fish. Atlantic-wide average weights do not match local fish sizes, so the app uses mean weights and percentiles measured locally (4,074 fish).

## What it does

- Takes the landed weight (kg) of one species and returns the estimated number of fish.
- Converts gutted (GWT) and dressed (DWT) weight to round weight (RWT) before the calculation.
- Gives a likely range (80%) and a wide range (95%) for the number of fish in that landing.

## Method

1. Convert the landed weight to round weight with the presentation factor.
2. Central estimate: round weight divided by the local mean individual weight.
3. Ranges. Individual weights are modelled as lognormal. The spread (log-scale sigma) comes from the local P10 and P90; the location is set so the expected weight equals the measured mean, so the ranges are centred on the same value as the central estimate. Two sources of uncertainty are combined:
   - size variation between the fish in the landing;
   - uncertainty in the calibrated mean weight (its standard error).
4. For landings of up to about 3,000 expected fish, the app simulates 5,000 landings, drawing fish until the total weight is reached, and reports the 10th–90th and 2.5th–97.5th percentiles of the count. For larger landings it uses the normal approximation, with variance B·σ²/μ³ + (B·SE/μ²)², where B is round weight, μ the mean weight, σ² the variance of individual weight and SE the standard error of μ. Both methods give close results near the switch point.

Earlier versions divided the whole landing by P90 and by P10, which assumes every fish in the landing is either large or small. That gave bounds far wider than the real uncertainty (for 1,000 kg of blue marlin: 8 to 31 fish, against 13 to 18 now).

## Parameters

- `app/parametros_locales.csv`: per species sample size, mean weight, standard error, P10, P50 and P90 from the local measurements.
- `app/factores_conversion.csv`: conversion factors to round weight (BUM, SFA, WHM: GWT 1.12, DWT 1.20; SKJ: GWT 1.13, DWT 1.25). Source: pending documentation by the author.

To recalibrate, replace `parametros_locales.csv` with the output of the calibration script. The app code does not need to change.

## Calibration script

`R/calibrar_parametros.R` computes the parameter table from one row per measured fish (columns `codigo_iccat` and `peso_kg`, round weight in kg).

The raw measurements are not published. To try the script, the repository includes `data/ejemplo_mediciones_sinteticas.csv`. These weights are made up: they were generated at random with sample sizes and ranges similar to the real data, and they are not field measurements.

```bash
Rscript R/calibrar_parametros.R --generar-ejemplo        # regenerate the synthetic file
Rscript R/calibrar_parametros.R data/ejemplo_mediciones_sinteticas.csv
Rscript R/calibrar_parametros.R my_measurements.csv app/parametros_locales.csv
```

## Run locally

```r
install.packages("shiny")
shiny::runApp("app")
```

## Project structure

```
app/
  app.R                    # Shiny interface and server
  simulacion.R             # range calculation (simulation and normal approximation)
  parametros_locales.csv   # calibration parameters per species
  factores_conversion.csv  # presentation conversion factors
R/
  calibrar_parametros.R    # builds parametros_locales.csv from measurements
data/
  ejemplo_mediciones_sinteticas.csv   # synthetic example data, not real
README.md
```

## Roadmap

- Document the source of the conversion factors and check the gutted factor for skipjack.
- Recalibrate blue marlin and white marlin as new measurements come in.
- Record the period, gears and ports behind the calibration sample.

## Author

David Alexander Gómez Segredo, fisheries data analyst, Venezuela.
Contact: mathias110390@gmail.com
