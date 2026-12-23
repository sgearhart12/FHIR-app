// PREVENT base model, 10-year risk. Inputs use years, mmHg, mg/dL,
// mL/min/1.73 m² and kg/m². Coefficients are from Khan et al.
// https://doi.org/10.1161/CIRCULATIONAHA.123.067626
(function (root) {
  "use strict";

  // The term order matches the coefficient order for CVD and ASCVD.
  var cholesterolTerms = ["intercept", "age", "nonHdl", "hdl", "sbpLow", "sbpHigh",
    "diabetes", "smoker", "egfrLow", "egfrHigh", "bpMedication", "statin",
    "bpMedicationSbp", "statinNonHdl", "ageNonHdl", "ageHdl", "ageSbp",
    "ageDiabetes", "ageSmoker", "ageEgfr"];
  // Heart failure uses BMI and has its own set of terms.
  var heartFailureTerms = ["intercept", "age", "sbpLow", "sbpHigh", "diabetes", "smoker",
    "bmiLow", "bmiHigh", "egfrLow", "egfrHigh", "bpMedication", "bpMedicationSbp",
    "ageSbp", "ageDiabetes", "ageSmoker", "ageBmiHigh", "ageEgfr"];

  // Each outcome has separate coefficient sets for female and male inputs.
  var coefficients = {
    cvd: {
      female: [-3.307728, 0.7939329, 0.0305239, -0.1606857, -0.2394003, 0.360078,
        0.8667604, 0.5360739, 0.6045917, 0.0433769, 0.3151672, -0.1477655,
        -0.0663612, 0.1197879, -0.0819715, 0.0306769, -0.0946348, -0.27057, -0.078715, -0.1637806],
      male: [-3.031168, 0.7688528, 0.0736174, -0.0954431, -0.4347345, 0.3362658,
        0.7692857, 0.4386871, 0.5378979, 0.0164827, 0.288879, -0.1337349,
        -0.0475924, 0.150273, -0.0517874, 0.0191169, -0.1049477, -0.2251948, -0.0895067, -0.1543702]
    },
    ascvd: {
      female: [-3.819975, 0.719883, 0.1176967, -0.151185, -0.0835358, 0.3592852,
        0.8348585, 0.4831078, 0.4864619, 0.0397779, 0.2265309, -0.0592374,
        -0.0395762, 0.0844423, -0.0567839, 0.0325692, -0.1035985, -0.2417542, -0.0791142, -0.1671492],
      male: [-3.500655, 0.7099847, 0.1658663, -0.1144285, -0.2837212, 0.3239977,
        0.7189597, 0.3956973, 0.3690075, 0.0203619, 0.2036522, -0.0865581,
        -0.0322916, 0.114563, -0.0300005, 0.0232747, -0.0927024, -0.2018525, -0.0970527, -0.1217081]
    },
    hf: {
      female: [-4.310409, 0.8998235, -0.4559771, 0.3576505, 1.038346, 0.583916,
        -0.0072294, 0.2997706, 0.7451638, 0.0557087, 0.3534442, -0.0981511,
        -0.0946663, -0.3581041, -0.1159453, -0.003878, -0.1884289],
      male: [-3.946391, 0.8972642, -0.6811466, 0.3634461, 0.923776, 0.5023736,
        -0.0485841, 0.3726929, 0.6926917, 0.0251827, 0.2980922, -0.0497731,
        -0.1289201, -0.3040924, -0.1401688, 0.0068126, -0.1797778]
    }
  };

  function inRange(value, low, high) {
    return typeof value === "number" && Number.isFinite(value) && value >= low && value <= high;
  }

  // Reject missing or out-of-range inputs before calculating a risk.
  function validate(outcome, input) {
    if (!coefficients[outcome]) return "Unknown outcome.";
    if (input.sex !== "female" && input.sex !== "male") return "Confirm the model sex.";
    if (!inRange(input.age, 30, 79)) return "Age must be 30–79 years.";
    if (!inRange(input.sbp, 90, 200)) return "Systolic blood pressure must be 90–200 mmHg.";
    if (!inRange(input.egfr, 15, 140)) return "eGFR must be 15–140 mL/min/1.73 m².";
    if (typeof input.diabetes !== "boolean" || typeof input.smoker !== "boolean"
      || typeof input.bpMedication !== "boolean") return "Confirm diabetes, smoking and blood pressure medication use.";
    if (outcome === "hf") {
      if (!inRange(input.bmi, 18.5, 39.9)) return "BMI must be 18.5–39.9 kg/m².";
    } else {
      if (!inRange(input.total, 130, 320)) return "Measured total cholesterol must be 130–320 mg/dL.";
      if (!inRange(input.hdl, 20, 100) || input.total <= input.hdl) return "HDL must be 20–100 mg/dL and below total cholesterol.";
      if (typeof input.statin !== "boolean") return "Confirm current statin use.";
    }
    return "";
  }

  // Scale the measurements, combine the weighted terms, then convert log-odds to probability.
  function calculate(outcome, input) {
    var problem = validate(outcome, input);
    if (problem) return { error: problem };
    // These transformations center and scale values as specified by the equations.
    var a = (input.age - 55) / 10;
    var n = (input.total - input.hdl) * 0.02586 - 3.5;
    var h = (input.hdl * 0.02586 - 1.3) / 0.3;
    var sl = (Math.min(input.sbp, 110) - 110) / 20;
    var sh = (Math.max(input.sbp, 110) - 130) / 20;
    var gl = (Math.min(input.egfr, 60) - 60) / -15;
    var gh = (Math.max(input.egfr, 60) - 90) / -15;
    var bl = (Math.min(input.bmi, 30) - 25) / 5;
    var bh = (Math.max(input.bmi, 30) - 30) / 5;
    var f = {
      intercept: 1, age: a, nonHdl: n, hdl: h, sbpLow: sl, sbpHigh: sh,
      diabetes: +input.diabetes, smoker: +input.smoker, egfrLow: gl, egfrHigh: gh,
      bpMedication: +input.bpMedication, statin: +input.statin,
      bpMedicationSbp: +input.bpMedication * sh, statinNonHdl: +input.statin * n,
      ageNonHdl: a * n, ageHdl: a * h, ageSbp: a * sh, ageDiabetes: a * input.diabetes,
      ageSmoker: a * input.smoker, ageEgfr: a * gl, bmiLow: bl, bmiHigh: bh, ageBmiHigh: a * bh
    };
    var terms = outcome === "hf" ? heartFailureTerms : cholesterolTerms;
    var weights = coefficients[outcome][input.sex];
    var logOdds = terms.reduce(function (sum, term, i) { return sum + weights[i] * f[term]; }, 0);
    return { probability: 1 / (1 + Math.exp(-logOdds)) };
  }

  root.PreventBase = { calculate: calculate };
})(globalThis);
