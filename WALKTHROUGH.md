# PREVENT app walkthrough

This guide follows the app from the visible patient record to the risk estimates and the patient guidance page. Open `index.html` alongside it and search for the function names below. The comments near those functions explain their jobs.

## 1. Purpose and main feature

The app is a clinician-facing demonstration of cardiovascular risk review. It displays a patient record, recent measurements and recorded clinical indicators. After reviewing the information, the provider can select the confirmation checkbox and calculate 10-year PREVENT estimates for total CVD, ASCVD and heart failure.

The app adds a clinical results layout, unit conversions, adult BMI categories, medication and history indicators, PREVENT calculations and a patient guidance QR code to a basic patient-viewing experience. The exact differences from any particular starter version depend on that version.

## 2. FHIR data and how it is used

A FHIR resource is a structured record. A search can return a Bundle containing multiple resources.

- **Patient** supplies the name, birth date, the postal code only from a `Patient.address` entry marked `use: home`, and (when present) the US Core birth-sex extension. `patientSexInfo` uses that extension first. If it is missing or has no usable male/female value, the app may use `Patient.gender` when its value is `male`, `female`, `other` or `unknown`; the patient display marks this as a proxy. `showPatient` displays the value and note, while `formatBirthSex` passes the value to the PREVENT calculation only when it is male or female; other values remain display-only. Age is calculated from birth date.
- **Observation** supplies measurements. `loadObservations` searches for the patient's observations using the configured LOINC codes. `showObservations` and `latestByCode` select recent results for display. Blood pressure may be a panel with components or a systolic observation.
- **Condition** supplies diagnosis codes. `loadDiabetesHistory` compares them with the app's configured diabetes list. A match counts only when `Condition.verificationStatus` is `confirmed` in the FHIR condition verification status code system and `abatementDateTime` is absent.
- **MedicationRequest** supplies prescription orders. A completed request counts when its `dispenseRequest.validityPeriod` overlaps the past six months. The app treats a missing end as ongoing and requires a known start date. This period describes when supply was authorized, not proof that the patient took it.
- **MedicationStatement** supplies patient-linked medication-use records. Active statements are counted.
- **MedicationDispense** supplies patient-linked dispensing events. Completed dispenses count when they were handed over within the past six months, using `whenHandedOver`.
- **Smoking observations** use LOINC 63611-8. The displayed indicator looks back one year. The PREVENT input uses the latest usable response recorded within the past year. LOINC 63611-8 itself asks whether the person smoked in the previous 30 days.

Only the FHIR `abatementDateTime` field is checked here. Other `abatement[x]` forms are not filtered by this condition. The app can display recorded BMI or calculate it from height and weight when appropriate units are available. The displayed total cholesterol can be calculated as HDL plus LDL when the latest values share a calendar date. PREVENT uses a recorded total cholesterol observation for its cholesterol input.

## 3. SMART workflow and application workflow

In `launch.html`, the sign-in page starts with the SMART Health IT R4 sandbox URL. For another launcher setup, paste the launcher's **Server's FHIR Base URL** and select **Continue to SMART sign-in**. The page calls `FHIR.oauth2.authorize()`; the SMART server handles authorization and returns the browser to `index.html`. There, `FHIR.oauth2.ready()` completes the return and prepares the client for FHIR requests.

In `index.html`, the page displays the patient identity and recent results before the provider confirms review. The form's submit handler collects the prepared values and calls `PreventBase.calculate` for each outcome. The application then displays either a percentage or an explanation of why an estimate is unavailable.

## 4. Reading the results

- `renderResult` displays a value and its calendar date. Missing values may appear as “Not recorded” or “Not available.”
- `renderBMICategory` applies adult categories and colors when age is at least 20 and BMI is available.
- `readPreventMeasurements` converts supported units for calculation. `prevent.js` validates inputs, scales them, combines the outcome-specific coefficients and converts log-odds to a probability.
- The model checks age and measurement ranges. Missing required inputs or unsupported values prevent the affected estimate from being shown.
- A “No” based on a code search means no match was found in the records examined. It does not establish that the patient has no condition or takes no medication. Review the actual clinical history and medication list.

## 5. Responsible use

Use fictional patient data for demonstrations and testing. The app is a prototype and has not been validated for clinical deployment. Results depend on the completeness, dates, units and coding of the available records. The provider must confirm whether primary-prevention estimates are appropriate for the patient. Verify calculations against the official AHA calculator before clinical use.

## 6. Patient guidance

After the provider submits the reviewed form, the QR code appears even when the score inputs are incomplete. It opens `patient-guidance.html`, which contains general dietary and physical activity guidance with links to the AHA and CDC. `showPatientGuidance` creates the link and QR image using `qrcode.mjs`.

The QR code contains the guidance page URL only. It does not contain patient identifiers, risk scores or an International Patient Summary (IPS). The page does not currently support sharing health records or SMART Health Links. A phone needs a reachable hosted URL to open the page.

## Where to look

| File | What to read |
| --- | --- |
| `index.html` | Page layout, clinical data display, result form and QR display |
| `prevent.js` | Input validation and the three 10-year risk calculations |
| `patient-guidance.html` | Patient-facing guidance and source links |
| `qrcode.mjs` | QR code generation library |
