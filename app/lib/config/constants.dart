// Constants used across the app
// ignore_for_file: constant_identifier_names

// API
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000/api',
);

// Magnetic matching thresholds
const double thresholdConfident = 1.5;
const double thresholdProbable = 3.0;

// Step detection
const double stepThreshold = 12.0;
const int minStepIntervalMs = 300;
const double defaultStepLength = 0.7; // meters

// Floor detection
const double floorHeightHpa = 0.4; // pressure change per floor

// Navigation
const double arrivalDistanceSteps = 3.0; // steps to consider "arrived"
const int voiceAlertIntervalMs = 5000; // min time between obstacle alerts
