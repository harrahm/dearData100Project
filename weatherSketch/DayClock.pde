class DayClock {

    // the raw data
    int day = 0; // 1 to 31
    int month = 0; // 1 to 12
    float[] rainMm = new float[24];
    boolean[] hourLogged = new boolean[24]; // false when asleep/not recored

    // calculated values
    float totalRainMm = 0; 
    int loggedHours = 0; //logged hours per day (different from totalLoggedhours which is sum of ALL days)
    int heaviestHour = -1;
    float heaviestHourRainMm = 0;
    boolean dryDay = false;

    //placement on the screen
    float centreX = 0, centreY = 0;
    float outerRadius;

    // set by place(), before the clock is drawn
    float scaleMaxMm;       // the shared scale, set by place() from the whole dataset
    boolean dateLabelVisible = true;

    DayClock(int day, int month) {
        this.day = day;
        this.month = month;
  }

  // DATA GOING IN

  void setHour(int hour, float rainAmountMm) {
    if (hour < 0 || hour > 23) return;
    rainMm[hour] = rainAmountMm;
    hourLogged[hour] = true;
  }

  void compute() {
    totalRainMm = 0;
    loggedHours = 0;
    heaviestHour = -1;
    heaviestHourRainMm = 0;

    for (int hour = 0; hour < 24; hour++) {
        if (!hourLogged[hour]) continue;

        loggedHours++;
        totalRainMm += rainMm[hour];

        if (rainMm[hour] > heaviestHourRainMm) {
            heaviestHourRainMm = rainMm[hour];
            heaviestHour = hour;
            
        }
    }

    // a dry day is when there was no rain in the hours i was awake for
    dryDay = (loggedHours > 0 && totalRainMm <= 0);
  }

  void place(float centreX, float centreY, float radius, float sharedMaxRainMm) {
    this.centreX = centreX;
    this.centreY = centreY;
    outerRadius = radius;
    scaleMaxMm = max(0.1f, sharedMaxRainMm);
  }

  // DATA GOING OUT

  boolean isLogged(int hour) {
    if (hour < 0 || hour > 23) return false;
    return hourLogged[hour];
  }

  int stateAt(int hour) {
    if (!isLogged(hour)) return HOUR_ASLEEP;
    return rainMm[hour] > 0 ? HOUR_RAIN : HOUR_NO_RAIN;
  }

  float rainMmAt(int hour) { 
    return isLogged(hour) ? rainMm[hour] : 0;
  }

  int rainyHourCount() {
    int count = 0;
    for (int hour = 0; hour < 24; hour++) {
        if (hourLogged[hour] && rainMm[hour] > 0) count++;
    }
    return count;
  }

  // adding the dates under each clock that gets drawn
  String dayAndMonth() {
    if (day <= 0 || month <= 0) return "";
    return twoDigits(day) + "/" + twoDigits(month);
  }

  String twoDigits(int value) {
    return value < 10 ? "0" + value : "" + value;
  }

  String fullDate() {
    if (day <= 0 || month <= 0) return "";
    return day + " " + monthName(month);
  }

  String monthName(int month) {
    String[] names = { "Jan", "Feb", "Mar", "Apr", "May", "Jun",
                     "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" };

    if (month < 1 || month > 12) return "?";
    
    return names[month - 1];
  }
  



}