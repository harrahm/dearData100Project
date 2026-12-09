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



}