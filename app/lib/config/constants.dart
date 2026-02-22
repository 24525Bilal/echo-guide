// Constants used across the app
// ignore_for_file: constant_identifier_names

// API
<<<<<<< HEAD
const String apiBaseUrl =
    'http://192.168.128.79:8000/api'; // Change to your server IP
=======
const String API_BASE_URL =
    'http://192.168.58.57:8000/api'; // LAN IP for phone access
>>>>>>> da9f36c4832f186e5008e969c1f39b25a741d19e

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
