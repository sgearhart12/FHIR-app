# PREVENT Patient Review App

A browser-based clinical demonstration that brings FHIR patient information together for cardiovascular risk review. Providers can review the displayed record, confirm that the information and primary-prevention context are appropriate, and calculate 10-year PREVENT estimates.

## Features

- Patient heading and demographics, including age, sex assigned at birth and postal code when recorded. If the birth-sex extension is missing or has no usable male/female value, `Patient.gender` may be shown as a clearly labeled proxy. The display can show male, female, other or unknown; only male/female values are passed to PREVENT.
- Recent height, weight, BMI, blood pressure, cholesterol and eGFR results, with supported unit conversions and calendar dates.
- Adult BMI categories with color labels, plus visual indicators for selected measurements outside the app's ideal ranges.
- Recorded diabetes history, smoking status, lipid-lowering therapy and antihypertensive indicators.
- A review checkbox and calculation button for total CVD, ASCVD and heart failure estimates.
- A patient guidance QR code after submission, including when missing inputs prevent calculation. The linked page provides general dietary and physical activity guidance.
- PREVENT attribution and linked references at the bottom of the app.

## How the data is used

| FHIR resource | Use |
| --- | --- |
| Patient | Name, birth date, age, postal code and sex assigned at birth when available; `Patient.gender` is shown as a clearly labeled proxy when the birth-sex extension is missing or has no usable male/female value |
| Observation | Recent measurements and coded smoking responses |
| Condition | Matching diabetes codes on confirmed conditions without abatementDateTime |
| MedicationRequest | Completed requests with a `dispenseRequest.validityPeriod` overlapping the past six months |
| MedicationStatement | Active medication-code matching |

| MedicationDispense | Completed dispenses handed over within the past six months |

The diabetes indicator only counts a matching diagnosis code when Condition.verificationStatus is confirmed and abatementDateTime is absent. The app selects recent measurement results using the dates in the records. BMI can be calculated from height and weight when a usable BMI observation is unavailable. The displayed total cholesterol can be calculated from HDL and LDL when their dates match. PREVENT uses a recorded total cholesterol measurement.

The smoking indicator displays a one-year lookback. The PREVENT calculation uses the latest usable cigarette response recorded within the past year. The LOINC 63611-8 question itself asks about cigarette use in the previous 30 days. Medication and diagnosis indicators depend on the configured code lists and available records. Medication therapy flags also count completed dispenses handed over within the past six months. Completed MedicationRequests count when their `dispenseRequest.validityPeriod` overlaps that same window; a missing end date is treated as ongoing, while a missing start date does not qualify.

## Using the app

1. Open the hosted app and view a patient record.
2. Review the patient information, recent results and clinical indicators.
3. Confirm the review and primary-prevention context, then select **Calculate 10-year risk**.
4. Review each estimate or its unavailable message.
5. Scan the QR code or open the patient guidance link to view general recommendations.

The QR code contains the guidance page URL only. It does not include patient identifiers, risk scores or an IPS. The page must be hosted at an address the patient's phone can reach.

## Files

| File | Purpose |
| --- | --- |
| [index.html](index.html) | Main page, clinical data display, review form and QR display |
| [launch.html](launch.html) | App entry page |
| [prevent.js](prevent.js) | Input validation and sex-specific 10-year PREVENT calculations |
| [patient-guidance.html](patient-guidance.html) | Mobile-friendly dietary and activity guidance |
| [qrcode.mjs](qrcode.mjs) | QR generation library, with MIT license |
| [WALKTHROUGH.md](WALKTHROUGH.md) | Beginner-friendly guide to the clinical code |

## Limitations and responsible use

Use fictional patient data for demonstrations. This prototype has not been validated for clinical deployment. Estimates depend on the completeness, units, dates and coding of the available records. Missing or out-of-range inputs can make a score unavailable.

A “No” from a code search means no matching record was found. Review the clinical history and medication list before relying on the result. PREVENT estimates are intended for primary prevention. The app currently calculates 10-year base-model estimates and does not calculate 30-year risk.

Verify results against the [American Heart Association PREVENT calculator](https://professional.heart.org/en/guidelines-and-statements/prevent-calculator) before any clinical use. Patient guidance is general and should be adapted with the care team.

## References

- Khan SS, Matsushita K, Sang Y, et al. Development and Validation of the American Heart Association’s PREVENT Equations. *Circulation*. 2024, 149(6), 430–449. [DOI](https://doi.org/10.1161/CIRCULATIONAHA.123.067626)
- Khan SS, Coresh J, Pencina MJ, et al. Novel Prediction Equations for Absolute Risk Assessment of Total Cardiovascular Disease Incorporating Cardiovascular-Kidney-Metabolic Health. *Circulation*. 2023, 148(24), 1982–2004. [DOI](https://doi.org/10.1161/CIR.0000000000001191)
- [AHA diet and lifestyle recommendations](https://www.heart.org/en/healthy-living/healthy-eating/eat-smart/nutrition-basics/aha-diet-and-lifestyle-recommendations)
- [CDC adult physical activity guidance](https://www.cdc.gov/physical-activity-basics/guidelines/adults.html)
