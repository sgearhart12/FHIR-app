# Risk Score Calculator App

This application is designed to automate patient risk score calculations, eliminating the need for providers to perform manual calculations or enter patient information into external risk calculator portals. This application uses PREVENT scores as an example. The American Heart Association’s 10-year PREVENT risk scores estimate a patient’s likelihood of developing cardiovascular disease over the next 10 years, including atherosclerotic cardiovascular disease (ASCVD), heart failure, and total cardiovascular disease (CVD). These estimates support clinical decision-making by identifying patients at increased cardiovascular risk, informing preventive treatment strategies, and guiding management of modifiable risk factors. PREVENT scores also facilitate patient counseling and shared decision-making regarding lifestyle modifications and preventive therapies. Risk estimates should be interpreted alongside clinical judgment, patient preferences, and current treatment guidelines rather than used as standalone diagnostic or treatment criteria.

In future iterations, the application may support the generation and automatic documentation of standardized clinical codes, including LOINC, SNOMED CT, and ICD-10-CM, to represent risk assessment results within the patient's electronic health record. This functionality could enable population-level risk stratification, longitudinal tracking, and clinical research. Please note that all patient data are synthetic. PREVENT scores are used for illustrative purposes only; this application is not associated with or endorsed by the American Heart Association and was created for educational training purposes only. 

## Requirement 1: Working app and clear purpose

This is a clinician-facing demonstration app for reviewing a patient's FHIR data and calculating PREVENT 10-year cardiovascular risk estimates. It addresses the time and transcription errors involved in manually collecting values and entering them into a separate calculator. A clinician can sign in through SMART, review the patient's identity and available measurements and history, confirm the review, and calculate the estimates. Compared with a basic SMART launch starter, this app adds a patient-specific results dashboard, FHIR-based input retrieval, BMI and display-only cholesterol fallbacks, the PREVENT calculations, and a QR link to general patient guidance.

## Launch instructions

The application works with available synthetic patients even if you skip the John Smith setup. John is a prepared demo patient with the measurements and history needed to exercise every PREVENT input.

### Optional: add John Smith before the demo

While this application will load for patients listed on the SMART FHIR sandbox, I recommend using patient John Smith to explore full functionality. Instructions for generating John Smith are provided here. 
1. Download [john-smith-upload.ps1](https://raw.githubusercontent.com/sgearhart12/FHIR-app/main/john-smith-upload.ps1).
2. Open PowerShell in the folder where you saved it. For the default Downloads folder:

   ```powershell
   Set-Location "$env:USERPROFILE\Downloads"
   .\john-smith-upload.ps1
   ```

3. Look for `201 Created` responses and the new Patient ID in the output. The script sends a synthetic FHIR transaction to `https://r4.smarthealthit.org`, the R4 server used by the app's patient picker. It creates John Smith, measurements, a confirmed diabetes Condition, and active statin and antihypertensive MedicationStatements.
4. Run the script once. It uses `POST`; running it again before the sandbox resets can create duplicate John Smith records. The public sandbox may periodically reset its data; you may need to recreate this patient if using the application across multiple days.

### Launch the app

1. Open [https://sgearhart12.github.io/FHIR-app/](https://sgearhart12.github.io/FHIR-app/).
2. Select **Sign in**, then click **Choose patient**.
3. In the patient picker, search for **John Smith**, select him, and submit the selection. The picker displays up to 50 patients per page.
4. Complete the SMART provider sign-in. You may sign in as any provider. The browser returns to the app with the selected patient.
5. A successful launch shows the patient's information, available results, and the PREVENT score section. Review the information, check the confirmation box, and calculate the scores. If required information is unavailable, the corresponding score explains what is missing.

If you skip the John Smith setup, choose another available synthetic patient. The patient picker searches the public SMART Health IT R4 FHIR server; the selected Patient ID is passed into the SMART provider launch. If a listed patient cannot be loaded after sign-in, the SMART simulation may not be able to access that patient's record.

## Requirement 2: FHIR data retrieval and use

### FHIR resources and elements

| Resource | FHIR elements used | Constraints applied |
| --- | --- | --- |
| **Patient** | `id`, `name`, `birthDate`, `gender`, the US Core birth-sex extension, and `address.postalCode` | The authorized Patient is read first. The birth-sex extension is preferred; if it has no usable M/F value, the app displays `Patient.gender` as a proxy, flagging for review. Only values of Male/Female will be allowable in PREVENT score calculation. The app displays a postal code only from a `Patient.address` entry marked `use: home`. If no home address has a postal code, it shows “Not recorded.” Age is calculated from `birthDate`; PREVENT supports ages 30–79. |
| **Observation** | `code.coding`, `status`, `effectiveDateTime` (fallback `issued`), `valueQuantity`, `component`, and `valueCodeableConcept` | The main patient-scoped Observation search requests these LOINC codes:

- Total cholesterol: `2093-3`
- Height: `8302-2`
- Weight: `29463-7`
- BMI: `39156-5`, or calculated from height and weight
- Blood-pressure panel: `85354-9`
- Systolic and diastolic blood pressure: `8480-6`, `8462-4`
- HDL and LDL cholesterol: `2085-9`, `13457-7`
- eGFR: `96591-3`, `78006-4`, `50210-4`, `96592-1`, `50384-7`, `98979-8`, `77147-7`, `62238-1`, `48643-1`, `50044-7`, `88293-6`, `98980-6`, `94677-2`, `102097-3`, `88294-4`, `48642-3`

A separate smoking search uses LOINC `63611-8`, restricted to dates within the last year. The app recognizes response `LA33-6` as Yes for current cigarette use. No coded response is shown as “Not recorded”; other returned coded responses are shown as No. For PREVENT, the latest values with status of final, amended or corrected are allowed.  |
| **Condition** | `code.coding`, `verificationStatus.coding`, `abatementDateTime` | Aligned with value set "Diabetes" OID: 2.16.840.1.113883.3.464.1003.103.12.1001 where verification is `confirmed`, and `abatementDateTime` is absent. |
| **MedicationRequest** | `status`, `dispenseRequest.validityPeriod`, `medicationCodeableConcept` or `medicationReference` | Lipid Lowering Therapy based on value sets "High Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1572, "Moderate Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1575, and "Low Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1574. Antihypertensives based on value set "Antihypertensive Medications" OID: 2.16.840.1.113762.1.4.1178.10. Only `completed` requests with a validity period overlapping the past six months count. A start is required; a missing end is treated as ongoing. |
| **MedicationStatement** | `status`, `medicationCodeableConcept` or `medicationReference` | Lipid Lowering Therapy based on value sets "High Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1572, "Moderate Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1575, and "Low Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1574. Antihypertensives based on value set "Antihypertensive Medications" OID: 2.16.840.1.113762.1.4.1178.10. Only `active` statements count. |
| **MedicationDispense** | `status`, `whenHandedOver`, `medicationCodeableConcept` or `medicationReference` | Lipid Lowering Therapy based on value sets "High Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1572, "Moderate Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1575, and "Low Intensity Statin Therapy" OID: 2.16.840.1.113883.3.526.3.1574. Antihypertensives based on value set "Antihypertensive Medications" OID: 2.16.840.1.113762.1.4.1178.10. Only `completed` dispenses handed over within the past six months count. |
| **Medication** | `code.coding`, reached through a medication reference | The app resolves referenced Medication resources to check their RxNorm code; it does not run a separate Medication search. |

## Requirement 3: SMART workflow and settings

The browser app uses the SMART JavaScript client library **`fhirclient@3.0.1`**, loaded from jsDelivr in `launch.html`. It is a public browser client; the app has no client secret.

| Setting | Current value | What it does |
| --- | --- | --- |
| Patient picker | SMART patient-browser R4 configuration, with 50 patients per page | Lets the provider search and select a patient ID from the public R4 test server at `https://r4.smarthealthit.org`. |
| FHIR version/server | R4 SMART Health IT simulation URL built after patient selection: `https://launch.smarthealthit.org/v/r4/sim/{encoded-launch-options}/fhir` | Identifies the protected SMART FHIR endpoint for the authorization flow. The selected patient ID is part of the encoded launch options. |
| Client ID | `my_web_app` | Identifies this app to the SMART server. It is public and is not a password or access token. |
| Launch type | Provider standalone, launch option `2`, with the selected patient ID | Starts a provider sign-in with the selected synthetic Patient in context. |
| Redirect URI | `index.html` | Receives the browser after SMART authorization. |
| Scopes | `launch/patient openid fhirUser patient/Patient.read patient/Observation.read patient/Condition.read patient/MedicationRequest.read patient/MedicationStatement.read patient/MedicationDispense.read patient/Medication.read` | Requests patient context, identity claims, and read access to the listed patient resources. No write scopes are requested. |

Scope meanings:

- `launch/patient`: asks the standalone server to establish a Patient context.
- `openid` and `fhirUser`: request the authenticated user's identity information.
- `patient/Patient.read`, `patient/Observation.read`, `patient/Condition.read`, `patient/MedicationRequest.read`, `patient/MedicationStatement.read`, `patient/MedicationDispense.read`, and `patient/Medication.read`: request read access to those resource types for the selected patient. MedicationDispense access is needed for the completed-dispense search; Medication access lets the app inspect a referenced medication's code. These scopes do not authorize writes.
- Scopes shown here are requested scopes; the server may grant a different set. The app can make only requests allowed by the resulting token.

Authorization flow:

1. The provider clicks **Choose patient**. The external patient browser uses its R4 configuration and returns the selected Patient ID to the app.
2. `launch.html` puts that ID into provider-standalone launch options and builds the simulation FHIR URL used as `iss`.
3. `FHIR.oauth2.authorize()` starts SMART authorization with client ID `my_web_app`, the requested scopes, redirect URI `index.html`, and the generated `iss`. The browser goes to the SMART server for provider sign-in.
4. The SMART server returns the browser to `index.html` with an authorization code and state.
5. `FHIR.oauth2.ready()` lets `fhirclient` validate the return, exchange the authorization code for an access token when needed, and restore the authorized client session.
6. The app uses that client for `client.patient.read()` and patient-scoped FHIR searches. The library attaches the access token to FHIR requests; app code does not manually copy or log the token.

The essential calls are:

```js
// launch.html: after the patient picker returns an ID
FHIR.oauth2.authorize({
  clientId: "my_web_app",
  scope: "launch/patient openid fhirUser patient/Patient.read patient/Observation.read patient/Condition.read patient/MedicationRequest.read patient/MedicationStatement.read patient/MedicationDispense.read patient/Medication.read",
  redirectUri: "index.html",
  iss: sandboxIss
});

// index.html: restore authorization and read the selected patient
FHIR.oauth2.ready()
  .then(function (client) {
    return client.patient.read().then(function (patient) {
      // The app uses patient.id for its patient-scoped FHIR searches.
    });
  });
```

The patient picker uses the public R4 test server to find the selected ID. SMART authorization and subsequent app requests use the generated simulation URL. The PowerShell demo-data script seeds the public R4 server so John can appear in that picker.

## Requirement 4: Accurate and understandable information

### Missing data, partial records and score limits

- Individual missing values show “Not recorded”; a failed supporting search can show “Not available.”
- A “No” result means no matching code was found in the records and time window the app searched.
- Present parts of the record remain visible when other values are missing. The app does not fill gaps with guesses, except for the documented BMI calculation and display-only total-cholesterol sum.
- The provider sees an unavailable message for an estimate when its required input is missing or outside the supported range. Required inputs include male/female model sex, age 30–79, systolic blood pressure 90–200 mmHg, eGFR 15–140 mL/min/1.73 m², and diabetes, smoking and antihypertensive yes/no values. CVD and ASCVD additionally require measured total cholesterol 130–320 mg/dL, HDL 20–100 mg/dL and below total cholesterol, plus a classifiable statin yes/no value. Heart failure requires BMI 18.5–39.9 kg/m². The app calculates 10-year base-model estimates only.
- The patient-guidance QR code is still offered after calculation is attempted, including when a score is unavailable. It contains the guidance page URL only, not the patient record or score.

## Requirement 5: Responsible development

This application should not be used in place of clinical decision-making.

The default demo data comes from the public SMART Health IT R4 sandbox and is synthetic. The sign-in page can also connect to another FHIR server selected through SMART Launcher; use synthetic test records for demos and recordings. Public test servers are shared and may reset or expose test records to other developers.

The app requests patient-scoped read access for the listed resource types. It has no write scopes and does not create or update FHIR records. It retrieves only the Patient, matching observations, matching conditions and medication records described above, not the patient's complete chart. The SMART server can grant less access than requested; a denied or unsupported search can lead to “Not available” or missing data.

The client ID in the source is public configuration, not a secret. The repository contains no client secret, password or access token. Users enter credentials on the SMART authorization server; this app does not ask for or store their password. `fhirclient` manages the authorization response and token at runtime in the browser.

For demos and recordings, use synthetic records only. Start recording after sign-in has returned to the app, and keep passwords, authorization callback URLs/codes, browser storage, developer tools and any access tokens out of the recording. Sign out before sharing a browser session. Do not commit credentials, tokens, or private server configuration to GitHub.

## Files

| File | Purpose |
| --- | --- |
| [index.html](index.html) | Main page, clinical data display, review form and QR display |
| [launch.html](launch.html) | Patient-selection page and SMART provider sign-in launch |
| [prevent.js](prevent.js) | Input validation and sex-specific 10-year PREVENT calculations |
| [john-smith-upload.ps1](john-smith-upload.ps1) | Optional PowerShell uploader for the synthetic John Smith demo record |
| [patient-guidance.html](patient-guidance.html) | Mobile-friendly dietary and activity guidance |
| [qrcode.mjs](qrcode.mjs) | QR generation library, with MIT license |
| [WALKTHROUGH.md](WALKTHROUGH.md) | Beginner-friendly guide to the clinical code |


## References

- Khan SS, Matsushita K, Sang Y, et al. Development and Validation of the American Heart Association’s PREVENT Equations. *Circulation*. 2024, 149(6), 430–449. [DOI](https://doi.org/10.1161/CIRCULATIONAHA.123.067626)
- Khan SS, Coresh J, Pencina MJ, et al. Novel Prediction Equations for Absolute Risk Assessment of Total Cardiovascular Disease Incorporating Cardiovascular-Kidney-Metabolic Health. *Circulation*. 2023, 148(24), 1982–2004. [DOI](https://doi.org/10.1161/CIR.0000000000001191)
- [AHA diet and lifestyle recommendations](https://www.heart.org/en/healthy-living/healthy-eating/eat-smart/nutrition-basics/aha-diet-and-lifestyle-recommendations)
- [CDC adult physical activity guidance](https://www.cdc.gov/physical-activity-basics/guidelines/adults.html)


## Requirement 6: Not applicable

This app is designed for clinicians, not for patients to use directly, and its QR code opens general dietary and activity guidance only. It does not create an IPS, SMART Health Link, or QR-based workflow for patients to share their health information, so the optional “Kill the Clipboard” requirement does not apply.
