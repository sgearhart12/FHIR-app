$ErrorActionPreference = "Stop"

# The expanded R4 patient picker reads this public SMART FHIR R4 server.
$FhirBaseUrl = "https://r4.smarthealthit.org"
$RecordDate = (Get-Date).ToString("yyyy-MM-dd")
$PatientRef = "urn:uuid:11111111-1111-4111-8111-111111111111"
$RxNormSystem = "http://www.nlm.nih.gov/research/umls/rxnorm"
$LoincSystem = "http://loinc.org"
$UcumSystem = "http://unitsofmeasure.org"
$ObservationCategorySystem = "http://terminology.hl7.org/CodeSystem/observation-category"

function New-Entry {
  param([string]$Id, [hashtable]$Resource, [string]$Url)
  return @{
    fullUrl = "urn:uuid:$Id"
    resource = $Resource
    request = @{ method = "POST"; url = $Url }
  }
}

function New-Quantity {
  param([double]$Value, [string]$Unit, [string]$Code)
  return @{ value = $Value; unit = $Unit; system = $UcumSystem; code = $Code }
}

function New-Observation {
  param(
    [string]$Id,
    [string]$Code,
    [string]$Display,
    [string]$Category,
    [hashtable]$ValueQuantity
  )
  $resource = @{
    resourceType = "Observation"
    status = "final"
    category = @(@{ coding = @(@{ system = $ObservationCategorySystem; code = $Category }) })
    code = @{ coding = @(@{ system = $LoincSystem; code = $Code; display = $Display }) }
    subject = @{ reference = $PatientRef }
    effectiveDateTime = $RecordDate
    valueQuantity = $ValueQuantity
  }
  return New-Entry -Id $Id -Resource $resource -Url "Observation"
}

$patient = @{
  resourceType = "Patient"
  name = @(@{ family = "Smith"; given = @("John") })
  gender = "male"
  birthDate = "1990-01-01"
  extension = @(@{
    url = "http://hl7.org/fhir/us/core/StructureDefinition/us-core-birthsex"
    valueCode = "M"
  })
  address = @(@{
    line = @("123 Main Street")
    city = "Eugene"
    state = "OR"
    postalCode = "97401"
  })
}

$entries = @(
  (New-Entry -Id "11111111-1111-4111-8111-111111111111" -Resource $patient -Url "Patient"),
  (New-Observation -Id "22222222-2222-4222-8222-222222222201" -Code "2093-3" -Display "Total cholesterol" -Category "laboratory" -ValueQuantity (New-Quantity 147 "mg/dL" "mg/dL")),
  (New-Observation -Id "22222222-2222-4222-8222-222222222202" -Code "13457-7" -Display "LDL cholesterol" -Category "laboratory" -ValueQuantity (New-Quantity 95 "mg/dL" "mg/dL")),
  (New-Observation -Id "22222222-2222-4222-8222-222222222203" -Code "2085-9" -Display "HDL cholesterol" -Category "laboratory" -ValueQuantity (New-Quantity 52 "mg/dL" "mg/dL")),
  (New-Observation -Id "22222222-2222-4222-8222-222222222204" -Code "8302-2" -Display "Body height" -Category "vital-signs" -ValueQuantity (New-Quantity 1.75 "m" "m")),
  (New-Observation -Id "22222222-2222-4222-8222-222222222205" -Code "29463-7" -Display "Body weight" -Category "vital-signs" -ValueQuantity (New-Quantity 74.1 "kg" "kg")),
  (New-Observation -Id "22222222-2222-4222-8222-222222222206" -Code "39156-5" -Display "Body mass index" -Category "vital-signs" -ValueQuantity (New-Quantity 24.2 "kg/m2" "kg/m2")),
  (New-Observation -Id "22222222-2222-4222-8222-222222222207" -Code "96591-3" -Display "eGFR" -Category "laboratory" -ValueQuantity (New-Quantity 95 "mL/min/1.73 m2" "mL/min/{1.73_m2}")),
  (New-Entry -Id "22222222-2222-4222-8222-222222222208" -Resource @{
    resourceType = "Observation"
    status = "final"
    category = @(@{ coding = @(@{ system = $ObservationCategorySystem; code = "vital-signs" }) })
    code = @{ coding = @(@{ system = $LoincSystem; code = "85354-9"; display = "Blood pressure panel" }) }
    subject = @{ reference = $PatientRef }
    effectiveDateTime = $RecordDate
    component = @(
      @{
        code = @{ coding = @(@{ system = $LoincSystem; code = "8480-6"; display = "Systolic blood pressure" }) }
        valueQuantity = (New-Quantity 124 "mmHg" "mm[Hg]")
      },
      @{
        code = @{ coding = @(@{ system = $LoincSystem; code = "8462-4"; display = "Diastolic blood pressure" }) }
        valueQuantity = (New-Quantity 76 "mmHg" "mm[Hg]")
      }
    )
  } -Url "Observation"),
  (New-Entry -Id "22222222-2222-4222-8222-222222222209" -Resource @{
    resourceType = "Observation"
    status = "final"
    category = @(@{ coding = @(@{ system = $ObservationCategorySystem; code = "survey" }) })
    code = @{ coding = @(@{ system = $LoincSystem; code = "63611-8"; display = "Current cigarette smoker" }) }
    subject = @{ reference = $PatientRef }
    effectiveDateTime = $RecordDate
    valueCodeableConcept = @{ coding = @(@{ system = $LoincSystem; code = "LA33-6"; display = "Yes" }) }
  } -Url "Observation"),
  (New-Entry -Id "33333333-3333-4333-8333-333333333301" -Resource @{
    resourceType = "Condition"
    clinicalStatus = @{ coding = @(@{ system = "http://terminology.hl7.org/CodeSystem/condition-clinical"; code = "active" }) }
    verificationStatus = @{ coding = @(@{ system = "http://terminology.hl7.org/CodeSystem/condition-ver-status"; code = "confirmed" }) }
    category = @(@{ coding = @(@{ system = "http://terminology.hl7.org/CodeSystem/condition-category"; code = "problem-list-item" }) })
    code = @{ coding = @(@{ system = "http://snomed.info/sct"; code = "44054006"; display = "Type 2 diabetes mellitus" }) }
    subject = @{ reference = $PatientRef }
    onsetDateTime = "2024-03-15"
  } -Url "Condition"),
  (New-Entry -Id "44444444-4444-4444-8444-444444444401" -Resource @{
    resourceType = "MedicationStatement"
    status = "active"
    medicationCodeableConcept = @{ coding = @(@{ system = $RxNormSystem; code = "1422096" }) }
    subject = @{ reference = $PatientRef }
    effectiveDateTime = $RecordDate
  } -Url "MedicationStatement"),
  (New-Entry -Id "44444444-4444-4444-8444-444444444402" -Resource @{
    resourceType = "MedicationStatement"
    status = "active"
    medicationCodeableConcept = @{ coding = @(@{ system = $RxNormSystem; code = "197361" }) }
    subject = @{ reference = $PatientRef }
    effectiveDateTime = $RecordDate
  } -Url "MedicationStatement")
)

$bundle = @{
  resourceType = "Bundle"
  type = "transaction"
  entry = $entries
} | ConvertTo-Json -Depth 30

try {
  $response = Invoke-RestMethod -Method Post -Uri $FhirBaseUrl `
    -Headers @{ Accept = "application/fhir+json" } `
    -ContentType "application/fhir+json; charset=utf-8" `
    -Body $bundle

  Write-Host "FHIR transaction response: $($response.type)"
  foreach ($entry in $response.entry) {
    if ($entry.response) {
      Write-Host ("{0} {1}" -f $entry.response.status, $entry.response.location)
    }
  }

  $patientEntry = $response.entry | Where-Object { $_.response.location -like "Patient/*" } | Select-Object -First 1
  if ($patientEntry) {
    $patientId = ($patientEntry.response.location -split "/")[1]
    Write-Host "John Smith Patient ID: $patientId"
    Write-Host "Search for John Smith in the R4 patient picker."
  }
}
catch {
  Write-Error ("Upload failed: " + $_.Exception.Message)
  throw
}

