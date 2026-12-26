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

### How the data are used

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

The PREVENT statin input is derived from the same qualifying medication records. In the current implementation, a match in `LIPID_LOWERING_RXNORM_CODES` or a medication name containing a recognized statin name sets the statin input to Yes; classifiable qualifying medications without a match set it to No. If there are no qualifying records or any record cannot be classified, the input remains unknown and CVD/ASCVD estimates may be unavailable. There is no separate statin-only RxNorm set in the app. Heart-failure calculation does not require statin use.

The code lists below are RxNorm identifiers checked against `http://www.nlm.nih.gov/research/umls/rxnorm`. They apply to medication records that meet the status and date rules above. The lists mirror the sets in `index.html`.

<details>
<summary>Lipid-lowering RxNorm codes (62)</summary>

```text
1422096 1422099 200345 2167565 2167569 2535745 2535749 259255 404011 404013 476351 597984 597990 597993 617311 859419 859751 1790679
197903 197904 310404 310405 312962 314231 433849 476345 904458 904467 1422093 1944264 197905 198211 2001262 2001266 2167557 2167573
2535747 2535750 2689112 2689121 2689125 312961 359731 359732 360507 476349 476350 597967 597971 597974 597977 597980 597987 617310
617312 859424 859747 861643 861648 861652 904475 904481
```

</details>

<details>
<summary>Antihypertensive RxNorm codes (444)</summary>

```text
1000001 1011710 1011713 1011736 1011739 1011750 1011753 1013930 104232 1091646 1091652 1234256 1235144 1235151 1251903 1297753 1297757 1299859
1299871 1299890 1299896 1299897 1361019 1361023 1423767 1435624 1495058 153822 153823 1593725 1600716 1600724 1600728 1606347 1606349 1656340
1656349 1656354 1665057 1665061 1719286 1719290 1719291 1727569 1727572 1729200 1729205 1736541 1736546 1744259 1790239 1790245 1790247 1791229
1791232 1791233 1791240 1798281 1806884 1812011 1812013 1812015 1876368 1922720 1922763 1922765 1923422 1923424 1923426 197361 197379 197380
197381 197382 197383 197417 197418 197419 197436 197437 197438 197439 197475 197476 197498 197499 197500 197625 197626 197627
197628 197730 197731 197732 197745 197746 197770 197815 197816 197848 197849 197884 197885 197886 197887 197951 197956 197958
197960 197963 197978 197979 197986 197987 198000 198001 198006 198007 198008 198032 198033 198034 198035 198036 198037 198104
198105 198141 198188 198189 198222 198223 198224 198225 198284 198285 198286 198312 198313 198316 198369 198370 198371 198372
199351 199352 199353 199903 1999031 1999033 1999035 1999037 1999185 200031 200032 200033 200094 200095 200096 200284 200285 204452
2047715 2047716 2047717 2052423 205304 205305 205326 2184120 2361311 240793 2477889 2479564 2479567 251856 251857 2586036 260376 261962
282486 282755 283316 283317 308135 308136 308962 308963 308964 309198 310140 310429 310792 310793 310796 310797 310798 310809
310812 310818 311353 311354 311671 311984 311985 312593 312594 312748 312749 312750 313096 313215 313217 313219 313988 314076
314077 314203 317173 349199 349200 349201 349353 349373 349401 349405 349483 351256 351257 351292 351293 360344 387013 401965
401968 402695 402696 402698 403853 403854 403855 404011 404013 429503 477130 484152 485471 562518 562520 577776 578325 578330
597967 597971 597974 597977 597980 597984 597987 597990 597993 617325 636042 636045 636360 636361 639537 686924 722126 722131
722134 722137 727575 730861 730866 730869 730872 751612 751618 763519 763574 763589 790489 802749 827073 830795 830801 830837
830845 830861 830865 830869 830872 830874 830877 830879 830882 830897 830900 831054 831102 831103 831359 833217 845488 848131
848135 848140 848145 848151 854901 854905 854908 854916 854919 854925 854984 854988 856422 856429 856443 856448 856457 856460
856481 856519 856535 856556 856569 856578 856724 856733 857166 857169 857174 857183 857187 858580 858587 858599 858603 858607
858613 858616 858804 858810 858813 858817 858824 858828 860510 860516 860522 860532 861402 862006 862013 862019 862025 866412
866419 866427 866436 866452 866479 866482 866491 866508 866511 866514 866924 876514 876519 876524 876529 884173 884185 884189
884198 884203 884221 884225 896758 896762 896766 896771 897584 897590 897596 897612 897618 897624 897630 897640 897649 897659
897666 897683 897722 897781 897783 897844 897853 898316 898342 898346 898350 898353 898356 898359 898362 898367 898372 898378
898687 898690 898719 898723 904589 904630 905199 905222 905225 905377 905395 966571 977880 977883 979432 979464 979468 979471
979480 979485 979492 998671 998675 998679 998685 998689 999967 999986 999991 999996
```

</details>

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
