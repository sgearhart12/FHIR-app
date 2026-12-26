# Risk Score Calculator App

This application is designed to automate patient risk score calculations, eliminating the need for providers to perform manual calculations or enter patient information into external risk calculator portals. This application uses PREVENT scores as an example. The American Heart Association’s 10-year PREVENT risk scores estimate a patient’s likelihood of developing cardiovascular disease over the next 10 years, including atherosclerotic cardiovascular disease (ASCVD), heart failure, and total cardiovascular disease (CVD). These estimates support clinical decision-making by identifying patients at increased cardiovascular risk, informing preventive treatment strategies, and guiding management of modifiable risk factors. PREVENT scores also facilitate patient counseling and shared decision-making regarding lifestyle modifications and preventive therapies. Risk estimates should be interpreted alongside clinical judgment, patient preferences, and current treatment guidelines rather than used as standalone diagnostic or treatment criteria.

In future iterations, the application may support the generation and automatic documentation of standardized clinical codes, including LOINC, SNOMED CT, and ICD-10-CM, to represent risk assessment results within the patient's electronic health record. This functionality could enable population-level risk stratification, longitudinal tracking, and clinical research. Please note that all patient data are synthetic. PREVENT scores are used for illustrative purposes only; this application is not associated with or endorsed by the American Heart Association and was created for educational training purposes only. 

## Requirement 1: Working app and clear purpose

This is a clinician-facing demonstration app for reviewing a patient's FHIR data and calculating PREVENT 10-year cardiovascular risk estimates. It addresses the time and transcription errors involved in manually collecting values and entering them into a separate calculator. A clinician can sign in through SMART, review the patient's identity and available measurements and history, confirm the review, and calculate the estimates. Compared with a basic SMART launch starter, this app adds a patient-specific results dashboard, FHIR-based input retrieval, BMI and display-only cholesterol fallbacks, the PREVENT calculations, and a QR link to general patient guidance.

## Launch instructions

The application works with available synthetic patients even if you skip the John Smith setup. John is a prepared demo patient with the measurements and history needed to exercise every PREVENT input.

### Optional: add John Smith before the demo

The app also works with other available patients. John Smith is a prepared synthetic demo record with values for the PREVENT calculator.

The uploader is a PowerShell `.ps1` text file that works on Windows and Mac. Some browsers show its text when clicked instead of downloading it. Use the commands below to save it directly to Downloads and run it.

**Windows**

1. Open the **Start** menu, type **PowerShell**, and open **Windows PowerShell**. Do not run it as administrator.
2. At the PowerShell prompt, paste these lines and press Enter:

   ```powershell
   $scriptPath = Join-Path $HOME "Downloads\john-smith-upload.ps1"
   Invoke-WebRequest -Uri "https://raw.githubusercontent.com/sgearhart12/FHIR-app/main/john-smith-upload.ps1" -OutFile $scriptPath
   Unblock-File -Path $scriptPath
   & $scriptPath
   ```

**Mac**

1. Open **Terminal** from Applications > Utilities. If PowerShell 7 is not installed, follow [Microsoft's macOS installation instructions](https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-macos). The PowerShell command on Mac is `pwsh`.
2. At the Terminal prompt, paste this line and press Return to download the file:

   ```sh
   curl -fL "https://raw.githubusercontent.com/sgearhart12/FHIR-app/main/john-smith-upload.ps1" -o "$HOME/Downloads/john-smith-upload.ps1"
   ```

3. Then paste this line and press Return to run the script:

   ```sh
   pwsh -File "$HOME/Downloads/john-smith-upload.ps1"
   ```

If PowerShell says that running scripts is disabled, use the temporary option for this one session:

- **Windows PowerShell:** At the same PowerShell prompt, enter:
  ```powershell
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  & "$HOME\Downloads\john-smith-upload.ps1"
  ```
  If asked to confirm the temporary policy change, enter `Y`. It applies only to that open PowerShell window and resets when you close it.
- **Mac:** Run the script with a process-only policy override:
  ```sh
  pwsh -ExecutionPolicy Bypass -File "$HOME/Downloads/john-smith-upload.ps1"
  ```

If a work or school device says the setting is controlled by an administrator, follow that organization’s guidance instead of trying to override it.

On either system, wait for `201 Created` responses and the new Patient ID. If your Downloads folder is stored somewhere else, change the path in the command. The script sends a synthetic FHIR transaction to `https://r4.smarthealthit.org`, the R4 server used by the app's patient picker. It creates John Smith, measurements, a confirmed diabetes Condition, and active statin and antihypertensive MedicationStatements.

The script uses `POST`, so run it once. Running it again before the sandbox resets may create duplicate John Smith records. Public sandbox data may periodically reset.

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
| **Observation** | `code.coding`, `status`, `effectiveDateTime` (fallback `issued`), `valueQuantity`, `component`, and `valueCodeableConcept` | The main patient-scoped Observation search requests these LOINC codes: Total cholesterol: `2093-3`, Height: `8302-2`, Weight: `29463-7`, BMI: `39156-5`, or calculated from height and weight, Blood-pressure panel: `85354-9`, Systolic and diastolic blood pressure: `8480-6`, `8462-4`, HDL and LDL cholesterol: `2085-9`, `13457-7`, eGFR: `96591-3`, `78006-4`, `50210-4`, `96592-1`, `50384-7`, `98979-8`, `77147-7`, `62238-1`, `48643-1`, `50044-7`, `88293-6`, `98980-6`, `94677-2`, `102097-3`, `88294-4`, `48642-3`. A separate smoking search uses LOINC `63611-8`, restricted to dates within the last year. The app recognizes response `LA33-6` as Yes for current cigarette use. No coded response is shown as “Not recorded”; other returned coded responses are shown as No. For PREVENT, the latest values with status of final, amended or corrected are allowed.  |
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

- Individual missing values show “Not recorded”; a failed supporting search can show “Not available.” A “No” result means no matching code was found in the records and search window the app checked; it is not proof that the condition or medication is absent from the patient's life.
- The app keeps returned information visible when another field is missing. It uses these specific fallbacks: if the US Core birth-sex extension does not contain a usable M/F value, a recognized `Patient.gender` is shown as a labeled proxy; BMI can be calculated from height and weight; and total cholesterol can be displayed as HDL + LDL when their dates and units match. The HDL + LDL sum is display-only: PREVENT requires a measured total-cholesterol Observation coded `2093-3`.
- The app selects the newest matching coded result for display. There is no general lookback limit for measurements; the current-cigarette Observation is limited to the past year. PREVENT uses dated Observations with status `final`, `amended`, or `corrected`.
- PREVENT estimates are unavailable when required inputs are missing or outside the model's supported ranges. All outcomes need male/female model sex, age 30–79, systolic blood pressure 90–200 mmHg, eGFR 15–140 mL/min/1.73 m², and yes/no inputs for diabetes, smoking, and antihypertensive use. CVD and ASCVD also need measured total cholesterol 130–320 mg/dL, HDL 20–100 mg/dL and below total cholesterol, and a classifiable statin yes/no input. Heart failure also needs BMI 18.5–39.9 kg/m². The app calculates 10-year base-model estimates only.
- A gender proxy of `other` or `unknown` may be displayed, but is not accepted as a PREVENT model sex. The app does not infer missing clinical values.
- After calculation is attempted, the patient-guidance QR code is offered even if one or more scores are unavailable. It encodes only the general guidance page URL; it does not include the patient record or score.

## Requirement 5: Responsible development

This application is an educational demonstration and should not replace clinical decision-making.

### Synthetic data and access

The patient picker searches the public SMART Health IT R4 FHIR server at `https://r4.smarthealthit.org`; SMART authorization and the app's FHIR requests then use the SMART Launcher simulation URL generated for the selected patient. The optional `john-smith-upload.ps1` script sends a synthetic John Smith Patient, Observations, Condition, and MedicationStatements to the public R4 server so he can appear in the picker. The app can also be used with other available synthetic patients without running the script. Public sandbox data can be shared with other developers and may be reset. The upload script uses POST, so running it again before a reset may create duplicate records.

### Secret protection and limitations

The browser app requests patient-scoped read access only. It does not create or update FHIR resources; the separate demo setup script is the only repository file that writes data, and it writes synthetic records to the public test server. The app reads only the selected patient's Patient resource, matching Observations, matching Conditions, and medication records described above, not the complete chart. Servers may grant fewer scopes than requested or deny a resource search; this can leave a field unavailable or missing.

The client ID in the source is public configuration, not a secret. The repository contains no client secret, password, or access token. Users enter credentials on the SMART authorization server; the app does not ask for or store their password. `fhirclient` handles the authorization response and token at runtime in the browser. The PowerShell uploader contains no credential or token.

For demos and recordings, use synthetic records only. Start recording after sign-in has returned to the app, and keep passwords, authorization callback URLs/codes, browser storage, developer tools, and access tokens out of the recording. Sign out before sharing a browser session. Do not commit credentials, tokens, or private server configuration to GitHub.

## Requirement 6: Not applicable

This app is designed for clinicians, not for patients to use directly, and its QR code opens general dietary and activity guidance only. It does not create an IPS, SMART Health Link, or QR-based workflow for patients to share their health information, so the optional “Kill the Clipboard” requirement does not apply.
