// Constants used across the app
// API
const String API_BASE_URL =
    'http://192.168.1.100:8000/api'; // Change to your server IP

// Magnetic matching thresholds
const double THRESHOLD_CONFIDENT = 1.5;
const double THRESHOLD_PROBABLE = 3.0;

// Step detection
const double STEP_THRESHOLD = 12.0;
const int MIN_STEP_INTERVAL_MS = 300;
const double DEFAULT_STEP_LENGTH = 0.7; // meters

// Floor detection
const double FLOOR_HEIGHT_HPA = 0.4; // pressure change per floor

// Navigation
const double ARRIVAL_DISTANCE_STEPS = 3.0; // steps to consider "arrived"
const int VOICE_ALERT_INTERVAL_MS = 5000; // min time between obstacle alerts
