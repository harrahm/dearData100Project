class DayClock {

    // the raw data
    int day = 0; // 1 to 31
    int month = 0; // 1 to 12
    float[] rainMm = new float[24];
    String[] intensityWords = new String[24];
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

    final float CORE_RADIUS_FRACTION = 0.42f;  // inner disc, big enough to read sleep
    final float MINIMUM_SPIKE_LENGTH = 3.0f;   // a 0.1 mm hour must still show
    // One wedge: 24 equal hours of the circle. The disc, the hover outline and
    // the hit test all need it, so the angle is defined once here.
    final float HOUR_ANGLE = TWO_PI / 24.0f;

    DayClock(int day, int month) {
        this.day = day;
        this.month = month;
    }

    // DATA GOING IN

    void setHour(int hour, float rainAmountMm, String intensityWord) {
        if (hour < 0 || hour > 23) return;
        rainMm[hour] = rainAmountMm;
        intensityWords[hour] = intensityWord;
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

    String intensityWordAt(int hour) {
        if (!isLogged(hour) || intensityWords[hour] == null) return "";
        return intensityWords[hour].trim();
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
    
    float discRadius() { 
        return outerRadius * CORE_RADIUS_FRACTION; 
    }

    // 00:00 at the top, running clockwise. The disc and the hover outline read
    // the angle from this one expression.
    float wedgeStartAngle(int hour) {
        return -HALF_PI + hour * HOUR_ANGLE;
    }

    // Millimetres -> radius, linear on a scale shared by every clock.
    float outerRadiusFor(float rainAmountMm) {
        float disc = discRadius();
        float room = outerRadius - disc;
        float fraction = constrain(rainAmountMm / scaleMaxMm, 0, 1);
        return disc + max(MINIMUM_SPIKE_LENGTH, fraction * room);
    }

    color colourForHour(int hour) {
        if (!isLogged(hour)) return ASLEEP;
        String intensityWord = intensityWordAt(hour).toLowerCase();
        if (intensityWord.equals("heavy")) return RAIN_HEAVY;
        if (intensityWord.equals("moderate")) return RAIN_MOD;
        if (intensityWord.equals("light")) return RAIN_LIGHT;
        if (intensityWord.equals("none")) return NO_RAIN;
        return colourForAmount(rainMm[hour]);
    }

    color colourForAmount(float rainAmountMm) {
        if (rainAmountMm <= 0) return NO_RAIN;
        if (rainAmountMm <= 2.5f) return RAIN_LIGHT;
        if (rainAmountMm <= 7.6f) return RAIN_MOD;
        return RAIN_HEAVY;
    }

    boolean isUnderMouse() {
        float hoverReach = outerRadius + 8;
        float offsetX = mouseSheetX - centreX;
        float offsetY = mouseSheetY - centreY;
        return offsetX * offsetX + offsetY * offsetY <= hoverReach * hoverReach;
    }

    int hourUnderMouse() {
        if (!isUnderMouse()) return -1;
        // atan2 grows clockwise on screen; a quarter turn puts 0 at the top
        float angle = atan2(mouseSheetY - centreY, mouseSheetX - centreX) + HALF_PI; // atan2 finds the angle from x axis to point x,y. used to find which wedge the mouse is over.
        if (angle < 0) angle += TWO_PI;   // atan2 gives (-PI, PI]: lift the negative half
        return ((int) (angle / HOUR_ANGLE)) % 24;
    }

    void render(boolean isHovered, int hoveredHour) {
        pushStyle();
        pushMatrix();
        translate(centreX, centreY);

        float disc = discRadius();

        //drawing ring just outside longest possible spike
        noFill();
        stroke(OUTLINE);
        strokeWeight(1);
        ellipse(0, 0, (outerRadius + 3) * 2, (outerRadius + 3) * 2);

        for (int hour = 0; hour < 24; hour++) {
            float startAngle = wedgeStartAngle(hour);
            float endAngle = startAngle + HOUR_ANGLE;

            // the hours state as a solid pie wedge from the centre
            noStroke();
            fill(colourForHour(hour));
            arc(0, 0, disc * 2, disc * 2, startAngle, endAngle, PIE);

            // the rain that hour, on top, growing our of the disc
            if (stateAt(hour) == HOUR_RAIN) {
                float spikeRadius = outerRadiusFor(rainMmAt(hour));
                arc(0, 0, spikeRadius * 2, spikeRadius * 2, startAngle, endAngle, PIE);
            }
        }

        // a paper dot stops the 24 wedges meeting in a black smear
        noStroke();
        fill(PAPER);
        ellipse(0, 0, 4, 4);

        // dry day ring
        if (dryDay) {
            noFill();
            stroke(DRY_RED);
            strokeWeight(2);
            ellipse(0, 0, disc * 2 + 7, disc * 2 + 7);
        }

        // hover feedback
        if (isHovered && hoveredHour >= 0 && hoveredHour < 24) {
            float startAngle = wedgeStartAngle(hoveredHour);
            float endAngle = startAngle + HOUR_ANGLE;
            float spikeRadius = (stateAt(hoveredHour) == HOUR_RAIN) ? outerRadiusFor(rainMmAt(hoveredHour)) : disc;
            stroke(INK);
            strokeWeight(1.6f);
            noFill();
            arc(0, 0, spikeRadius * 2, spikeRadius * 2, startAngle, endAngle, PIE);
        }
        if (isHovered) {
            noFill();
            stroke(INK);
            strokeWeight(1.2f);
            ellipse(0, 0, (outerRadius + 9) * 2, (outerRadius + 9) * 2);
        }

        popMatrix();

        // The date sits outside the translated frame, so the grid reads as a calendar.
        if (dateLabelVisible) {
            textAlign(CENTER, TOP);
            textSize(9);
            fill(isHovered ? INK : SOFT_INK);
            text(dayAndMonth(), centreX, centreY + outerRadius + 14);
        }

        popStyle();
    }


}