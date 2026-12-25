# Risk Score Calculator App

This application is designed to automate patient risk score calculations, eliminating the need for providers to perform manual calculations or enter patient information into external risk calculator portals. In future iterations, the application may support the generation and documentation of standardized clinical codes, including LOINC, SNOMED CT, and ICD-10-CM, to represent risk assessment results within the patient's electronic health record. This functionality could enable population-level risk stratification, longitudinal tracking, and clinical research. Please note that all patient data are synthetic. PREVENT scores are used for illustrative purposes only; this application is not associated with or endorsed by the American Heart Association and was created for educational training purposes only. 

## Purpose and intended users

This is a clinician-facing demonstration app for reviewing a patient's FHIR data and calculating PREVENT 10-year cardiovascular risk estimates. It addresses the time and transcription errors involved in manually collecting values and entering them into a separate calculator. A clinician can sign in through SMART, review the patient's identity and available measurements and history, confirm the review, and calculate the estimates. Compared with a basic SMART launch starter, this app adds a patient-specific results dashboard, FHIR-based input retrieval, BMI and display-only cholesterol fallbacks, the PREVENT calculations, and a QR link to general patient guidance.

## Launch Instructions
Repository: https://github.com/sgearhart12/FHIR-app
Launch: https://sgearhart12.github.io/FHIR-app/
To launch the application, open https://sgearhart12.github.io/FHIR-app/. Because you will need specific synthetic data to run the application, please enter https://launch.smarthealthit.org/v/r4/sim/WzIsIjUyMTY3NzEiLCIiLCJBVVRPIiwwLDAsMCwiIiwiIiwiIiwiIiwiIiwiIiwiIiwwLDEsIiJd/fhir into the app launcher. Approve the requested permissions. Select any practitioner to view patient "John Smith" and review his calculated risk score.

## FHIR resources and elements

| Resource | FHIR elements used | Constraints applied |
| --- | --- | --- |
| **Patient** | `id`, `name`, `birthDate`, `gender`, the US Core birth-sex extension, and `address.postalCode` | The authorized Patient is read first. The birth-sex extension is preferred; if it has no usable M/F value, the app displays a recognized `Patient.gender` as a clearly labeled proxy. Only Male/Female can be passed to PREVENT. The home address postal code is preferred, with another address used if no home postal code exists. Age is calculated from `birthDate`; PREVENT supports ages 30–79. |
| **Observation** | `code.coding`, `status`, `effectiveDateTime` (fallback `issued`), `valueQuantity`, `component`, and `valueCodeableConcept` | Measurement searches are patient-scoped and code-filtered. The newest matching measurement is displayed, with no general measurement lookback. Only final, amended or corrected observations with a usable date and supported numeric units are eligible for PREVENT inputs. Smoking observations have a one-year lookback. |
| **Condition** | `code.coding`, `verificationStatus.coding`, `abatementDateTime` | Diabetes counts only when a configured SNOMED or ICD-10 code matches, verification is `confirmed`, and `abatementDateTime` is absent. |
| **MedicationRequest** | `status`, `dispenseRequest.validityPeriod`, `medicationCodeableConcept` or `medicationReference` | Only `completed` requests with a validity period overlapping the past six months count. A start is required; a missing end is treated as ongoing. |
| **MedicationStatement** | `status`, `medicationCodeableConcept` or `medicationReference` | Only `active` statements count. There is no date cutoff for this status. |
| **MedicationDispense** | `status`, `whenHandedOver`, `medicationCodeableConcept` or `medicationReference` | Only `completed` dispenses handed over within the past six months count. |
| **Medication** | `code.coding`, reached through a medication reference | The app resolves referenced Medication resources to check their RxNorm code; it does not run a separate Medication search. |

### Observation codes

The main patient-scoped Observation search requests these LOINC codes:

- Total cholesterol: `2093-3`
- Height: `8302-2`
- Weight: `29463-7`
- BMI: `39156-5`
- Blood-pressure panel: `85354-9`
- Systolic and diastolic blood pressure: `8480-6`, `8462-4`
- HDL and LDL cholesterol: `2085-9`, `13457-7`
- eGFR: `96591-3`, `78006-4`, `50210-4`, `96592-1`, `50384-7`, `98979-8`, `77147-7`, `62238-1`, `48643-1`, `50044-7`, `88293-6`, `98980-6`, `94677-2`, `102097-3`, `88294-4`, `48642-3`

A separate smoking search uses LOINC `63611-8`, restricted to dates within the last year. The app recognizes response `LA33-6` as Yes for current cigarette use. No coded response is shown as “Not recorded”; other returned coded responses are shown as No. For PREVENT, the latest final, amended or corrected observation in that period must resolve to yes/no from `LA33-6`/`LA32-8` coding or a Boolean `valueBoolean`.

## How the data are used

The examples below use `{FHIR-base}` for the FHIR server base URL and `{patient-id}` for the patient returned by SMART authorization. The FHIR client follows paginated Bundles for searches. The app reads only the resources it requests for that patient; it does not display the full patient chart.

### Patient

After authorization, the app calls the client library's patient read, equivalent to:

```http
GET {FHIR-base}/Patient/{patient-id}
```

It displays the name, birth date, age, sex assigned at birth (or the labeled gender proxy), and postal code. Missing demographics display as “Not recorded.” If this read fails, the app asks the user to sign in again and does not proceed with the patient record.

### Observations

The measurement request is equivalent to:

```http
GET {FHIR-base}/Observation?patient={patient-id}&code=2093-3,8302-2,29463-7,39156-5,85354-9,8480-6,8462-4,2085-9,13457-7,...
```

It reads Bundle entries, finds the newest matching code, and displays available results with a date. Blood pressure can come from a `85354-9` panel's `8480-6` and `8462-4` components or from separate systolic/diastolic Observations.

BMI uses LOINC `39156-5` when a usable value is available. Otherwise, it is calculated from height and weight after supported unit conversion: kg/m² = kg ÷ m². Total cholesterol displays a direct `2093-3` result when available; otherwise the display can sum HDL and LDL only when their calendar dates and units match. **PREVENT itself requires a measured total-cholesterol Observation**; the display-only HDL + LDL fallback does not supply its calculator input.

eGFR uses the newest result matching any listed eGFR code. Numeric values are converted from supported units for the calculator. A missing or unsupported value displays “Not recorded” and can make the affected score unavailable.

The separate smoking request is equivalent to:

```http
GET {FHIR-base}/Observation?patient={patient-id}&code=http://loinc.org|63611-8&date=ge{one-year-cutoff}&_count=100
```

The UI shows Yes for response `LA33-6`, No for another returned coded response, and “Not recorded” if no coded response is found. For PREVENT, the latest final/amended/corrected response with a valid date in the past year must resolve to yes/no through `LA33-6`/`LA32-8` coding or a Boolean `valueBoolean`. If this request fails, the UI shows “Not available.”

If the main Observation request fails, the app shows an error that recent results could not be loaded while keeping patient identity visible. If only some matching results are returned, those results are displayed and other fields stay “Not recorded.”

### Conditions

```http
GET {FHIR-base}/Condition?patient={patient-id}&_count=200
```

The app follows pages and looks for configured diabetes diagnosis codes. It requires `verificationStatus.coding` with the standard condition-ver-status system and code `confirmed`, and no `abatementDateTime`. A match displays “Yes”; no match displays “No.” This is a code-search result, not proof that a patient does or does not have diabetes. A failed search displays “Not available.”

The SNOMED and ICD-10 code sets are maintained in `index.html` as `DIABETES_DIAGNOSIS_CODES` and `ICD10_SYSTEMS`.

### Medication records

The medication searches are equivalent to:

```http
GET {FHIR-base}/MedicationRequest?patient={patient-id}&status=completed&_count=100
GET {FHIR-base}/MedicationStatement?patient={patient-id}&status=active&_count=100
GET {FHIR-base}/MedicationDispense?patient={patient-id}&status=completed&whenhandedover=ge{six-month-cutoff}&_count=100
```

MedicationRequest records count only when `dispenseRequest.validityPeriod.start` is present and the period overlaps the previous six months. Active MedicationStatements count without a date limit. Completed MedicationDispenses count only when `whenHandedOver` falls in the previous six months. The medication code can be inline in `medicationCodeableConcept` or resolved from `medicationReference` to a Medication resource.

The app does not issue a separate Medication search. When a medication record contains a `medicationReference` such as `Medication/123`, fhirclient resolves that reference with a request equivalent to `GET {FHIR-base}/Medication/123`; the app then checks `Medication.code.coding`. Inline `medicationCodeableConcept` codes are checked directly. The lipid-lowering and antihypertensive indicators match medication codes against the RxNorm sets `LIPID_LOWERING_RXNORM_CODES` and `ANTIHYPERTENSIVE_RXNORM_CODES` in `index.html`. A completed medication search with no matching code displays No. A failed required medication query displays “Not available.” The MedicationDispense request is caught separately; if it fails, the app continues without its results.

The app requests `patient/MedicationDispense.read` for the completed-dispense search. Whether the server grants that scope depends on its SMART authorization policy; if access is denied or unsupported, the app catches the dispense-search failure and continues without those records.

The PREVENT statin input is Yes/No only when medication evidence can be classified. With no qualifying medication records or an unclassifiable medication, the statin input remains unknown, so CVD and ASCVD estimates can be unavailable. Heart-failure calculation does not require statin use.

### Missing data, partial records and score limits

- Individual missing values show “Not recorded”; a failed supporting search can show “Not available.”
- A “No” result means no matching code was found in the records and time window the app searched.
- Present parts of the record remain visible when other values are missing. The app does not fill gaps with guesses, except for the documented BMI calculation and display-only total-cholesterol sum.
- The provider sees an unavailable message for an estimate when its required input is missing or outside the supported range. Required inputs include male/female model sex, age 30–79, systolic blood pressure 90–200 mmHg, eGFR 15–140 mL/min/1.73 m², and diabetes, smoking and antihypertensive yes/no values. CVD and ASCVD additionally require measured total cholesterol 130–320 mg/dL, HDL 20–100 mg/dL and below total cholesterol, plus a classifiable statin yes/no value. Heart failure requires BMI 18.5–39.9 kg/m². The app calculates 10-year base-model estimates only.
- The patient-guidance QR code is still offered after calculation is attempted, including when a score is unavailable. It contains the guidance page URL only, not the patient record or score.

## SMART workflow and settings

The browser app uses the SMART JavaScript client library **`fhirclient@3.0.1`**, loaded from jsDelivr in `launch.html`. It is a public browser client; the app has no client secret.

| Setting | Current value | What it does |
| --- | --- | --- |
| FHIR version/server | SMART Health IT R4 sandbox by default; the sign-in page also accepts a FHIR base URL copied from SMART Launcher | Identifies the FHIR server. SMART discovery reads that server's authorization configuration. |
| Client ID | `my_web_app` | Identifies this app to the SMART server. It is public and is not a password or access token. |
| Launch type | Default launch options are patient standalone; a SMART Launcher-generated URL can represent another supported launch setup | Determines how the server establishes the user and patient context. |
| Redirect URI | `index.html` | Receives the browser after SMART authorization. It must be allowed by the server's client configuration. |
| Scopes | `launch/patient openid fhirUser patient/Patient.read patient/Observation.read patient/Condition.read patient/MedicationRequest.read patient/MedicationStatement.read patient/MedicationDispense.read patient/Medication.read` | Requests patient context, identity claims and read access to the listed patient resources. No write scopes are requested. |

Scope meanings:

- `launch/patient`: asks the standalone server to establish a Patient context.
- `openid` and `fhirUser`: request the authenticated user's identity information.
- `patient/Patient.read`, `patient/Observation.read`, `patient/Condition.read`, `patient/MedicationRequest.read`, `patient/MedicationStatement.read`, `patient/MedicationDispense.read`, and `patient/Medication.read`: request read access to those resource types for the selected patient. MedicationDispense access is needed for the completed-dispense search; Medication access lets the app inspect a referenced medication's code. These scopes do not authorize writes.
- Scopes shown here are requested scopes; the server may grant a different set. The app can make only requests allowed by the resulting token.

Authorization flow:

1. The user selects a launch type and patient in SMART Launcher if desired, then pastes its generated FHIR base URL into the sign-in page. The form validates the URL and calls `FHIR.oauth2.authorize()`.
2. `fhirclient` discovers SMART authorization and token endpoints from the server's SMART configuration and starts the OAuth authorization-code flow. The browser moves to the SMART server for sign-in and authorization.
3. The server returns the browser to `index.html` with an authorization code and state. The redirect URI is `index.html`.
4. `FHIR.oauth2.ready()` in `index.html` lets `fhirclient` validate the returned state, exchange the authorization code for an access token when needed, and restore the authorized client session.
5. The app uses that client for `client.patient.read()` and patient-scoped FHIR searches. The library attaches the access token to authorized FHIR requests; app code does not manually copy or log the token.

The calls in the app are:

```js
// launch.html
FHIR.oauth2.authorize({
  clientId: "my_web_app",
  scope: "launch/patient openid fhirUser patient/Patient.read patient/Observation.read patient/Condition.read patient/MedicationRequest.read patient/MedicationStatement.read patient/MedicationDispense.read patient/Medication.read",
  redirectUri: "index.html",
  iss: fhirBaseUrl
});

// index.html
FHIR.oauth2.ready()
  .then(function (client) {
    return client.patient.read().then(function (patient) {
      // The app uses patient.id for its patient-scoped FHIR searches.
    });
  });
```

`authorize()` starts SMART authorization with the entered FHIR server URL and requested settings. After the server redirects to `index.html`, `ready()` restores the authorized client session; the client library handles the code/token exchange and attaches the token to subsequent FHIR requests.

## Responsible development

The default demo data comes from the public SMART Health IT R4 sandbox and is synthetic. The sign-in page can also connect to another FHIR server selected through SMART Launcher; use synthetic test records for demos and recordings. Public test servers are shared and may reset or expose test records to other developers.

The app requests patient-scoped read access for the listed resource types. It has no write scopes and does not create or update FHIR records. It retrieves only the Patient, matching observations, matching conditions and medication records described above, not the patient's complete chart. The SMART server can grant less access than requested; a denied or unsupported search can lead to “Not available” or missing data.

The client ID in the source is public configuration, not a secret. The repository contains no client secret, password or access token. Users enter credentials on the SMART authorization server; this app does not ask for or store their password. `fhirclient` manages the authorization response and token at runtime in the browser.

For demos and recordings, use synthetic records only. Start recording after sign-in has returned to the app, and keep passwords, authorization callback URLs/codes, browser storage, developer tools and any access tokens out of the recording. Sign out before sharing a browser session. Do not commit credentials, tokens, or private server configuration to GitHub.

## Using the app

1. Open `launch.html` and connect to a SMART FHIR server.
2. Review the patient information, recent results and clinical indicators.
3. Confirm the review and primary-prevention context, then select **Calculate 10-year risk**.
4. Review each estimate or its unavailable message.
5. Scan the QR code or open the patient guidance link to view general recommendations.

## Files

| File | Purpose |
| --- | --- |
| [index.html](index.html) | Main page, clinical data display, review form and QR display |
| [launch.html](launch.html) | Sign-in page for choosing a SMART FHIR server and starting authorization |
| [prevent.js](prevent.js) | Input validation and sex-specific 10-year PREVENT calculations |
| [patient-guidance.html](patient-guidance.html) | Mobile-friendly dietary and activity guidance |
| [qrcode.mjs](qrcode.mjs) | QR generation library, with MIT license |
| [WALKTHROUGH.md](WALKTHROUGH.md) | Beginner-friendly guide to the clinical code |

## Limitations and responsible use

This is a demonstration prototype and has not been validated for clinical deployment. Estimates depend on the completeness, dates, units and coding of available records. Use synthetic data for demonstrations. A “No” from a code search means no matching record was found, not that a clinical condition or therapy is definitively absent. Review the record and verify results against the [American Heart Association PREVENT calculator](https://professional.heart.org/en/guidelines-and-statements/prevent-calculator) before clinical use.

The app calculates 10-year base-model estimates only; it does not calculate the PREVENT 30-year estimates. Patient guidance is general and should be adapted with the care team.

## References

- Khan SS, Matsushita K, Sang Y, et al. Development and Validation of the American Heart Association’s PREVENT Equations. *Circulation*. 2024, 149(6), 430–449. [DOI](https://doi.org/10.1161/CIRCULATIONAHA.123.067626)
- Khan SS, Coresh J, Pencina MJ, et al. Novel Prediction Equations for Absolute Risk Assessment of Total Cardiovascular Disease Incorporating Cardiovascular-Kidney-Metabolic Health. *Circulation*. 2023, 148(24), 1982–2004. [DOI](https://doi.org/10.1161/CIR.0000000000001191)
- [AHA diet and lifestyle recommendations](https://www.heart.org/en/healthy-living/healthy-eating/eat-smart/nutrition-basics/aha-diet-and-lifestyle-recommendations)
- [CDC adult physical activity guidance](https://www.cdc.gov/physical-activity-basics/guidelines/adults.html)


## Requirement 6: Not applicable

This app is designed for clinicians, not for patients to use directly, and its QR code opens general dietary and activity guidance only. It does not create an IPS, SMART Health Link, or QR-based workflow for patients to share their health information, so the optional “Kill the Clipboard” requirement does not apply.
