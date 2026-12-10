class Legend {

    float cardLeft = 1020;
    float cardTop = 166;      // clears the interaction card above it
    float cardWidth = 396;
    float cardHeight = 664;
    boolean visible = true;

    DayClock workedExample = null;
    DayClock smallSample = null, mediumSample = null, largeSample = null;

    void prepare(ArrayList<DayClock> allDays) {
        DayClock wettestDay = null;
        for (int index = 0; index < allDays.size(); index++) {
        DayClock day = allDays.get(index);
        if (wettestDay == null || day.totalRainMm > wettestDay.totalRainMm) {
            wettestDay = day;
        }
        }
        if (wettestDay != null) workedExample = copyOf(wettestDay);
        smallSample  = rainSample(1.0f);
        mediumSample = rainSample(2.5f);
        largeSample  = rainSample(sharedMaxRainMm);
    }

    // A detached copy, so the key can position and enlarge it without touching
    // the clock in the grid. Day and month are copied as the two integers they
    // are: nothing is parsed out of a string.
    DayClock copyOf(DayClock source) {
        DayClock copy = new DayClock(source.day, source.month);
        for (int hour = 0; hour < 24; hour++) {
            if (!source.isLogged(hour)) continue;
            copy.setHour(hour, source.rainMmAt(hour), source.intensityWordAt(hour));
        }
        return computedForKey(copy);
    }

    // One rainy hour at 00:00 on an otherwise dry, fully logged day for "spike length = millimetres". 
    // the caption is drawn by the key, not the clock.
    DayClock rainSample(float rainAmountMm) {
        DayClock sample = new DayClock(0, 0);
        for (int hour = 0; hour < 24; hour++) sample.setHour(hour, 0, "None");
        // No intensity word: DayClock shades this hour from its amount, using the
        // very rule the key prints beside it.
        sample.setHour(0, rainAmountMm, "");
        return computedForKey(sample);
    }

    DayClock computedForKey(DayClock clock) {
        clock.compute();
        clock.dateLabelVisible = false;   // the key prints its own caption
        return clock;
    }

    // drawing
    void render() {
        if (!visible) return;

        cardPanel(cardLeft, cardTop, cardWidth, cardHeight, 10, color(255, 251, 244, 236), OUTLINE, 1);

        float left = cardLeft + 22;
        float right = cardLeft + cardWidth - 22;
        float centreX = cardLeft + cardWidth * 0.5f;

        // title
        textAlign(LEFT, TOP);
        fill(INK);
        textSize(13);
        text("HOW TO READ A CLOCK", left, cardTop + 22);

        fill(SOFT_INK);
        textSize(11);
        text("- one circle is one day of 24 hours", left, cardTop + 46);
        text("- wedges run clockwise from 00:00 (top)", left, cardTop + 61);
        text("- inner disc = the hour's state", left, cardTop + 76);
        text("- spike past the disc = mm of rain", left, cardTop + 91);

        // example clock
        if (workedExample != null) {
            workedExample.place(centreX, cardTop + 206, 56, sharedMaxRainMm);
            workedExample.render(false, -1);

            textAlign(CENTER, CENTER);
            textSize(10);
            fill(SOFT_INK);
            text("00:00", centreX, cardTop + 206 - 56 - 12);
            text("12:00", centreX, cardTop + 206 + 56 + 12);
            textAlign(RIGHT, CENTER);
            text("18:00", centreX - 56 - 12, cardTop + 206);
            textAlign(LEFT, CENTER);
            text("06:00", centreX + 56 + 12, cardTop + 206);

            textAlign(CENTER, TOP);
            textSize(11);
            fill(INK);
            text("the wettest clock: " + workedExample.fullDate(), centreX, cardTop + 292);
            fill(SOFT_INK);
            text(nf(workedExample.totalRainMm, 1, 1) + " mm over "
            + workedExample.rainyHourCount() + " wet hours, "
            + workedExample.loggedHours + " hours logged", centreX, cardTop + 307);
        }

        // ---- inner disc key -------------------------------------------------
        textAlign(LEFT, TOP);
        fill(INK);
        textSize(12);
        text("INNER DISC = THE HOUR", left, cardTop + 336);

        colourRow(left, right, cardTop + 360, NO_RAIN,    "awake, no rain",      "0 mm");
        colourRow(left, right, cardTop + 380, RAIN_LIGHT, "light rain",          "0.1 - 2.5 mm");
        colourRow(left, right, cardTop + 400, RAIN_MOD,   "moderate rain",       "2.6 - 7.6 mm");
        colourRow(left, right, cardTop + 420, RAIN_HEAVY, "heavy rain",          "above 7.6 mm");
        colourRow(left, right, cardTop + 440, ASLEEP,     "asleep / not logged", "no data");

        // ---- dry day --------------------------------------------------------
        ringRow(left, right, cardTop + 464, DRY_RED, "red ring = a dry day", "no rain in any hour I logged");

        // ---- spike key ------------------------------------------------------
        textAlign(LEFT, TOP);
        fill(INK);
        textSize(12);
        text("SPIKE = MM OF RAIN IN THAT HOUR", left, cardTop + 508);

        drawSample(smallSample,  left + 30,  cardTop + 560, "1 mm");
        drawSample(mediumSample, left + 130, cardTop + 560, "2.5 mm");
        drawSample(largeSample,  left + 230, cardTop + 560,
            nf(sharedMaxRainMm, 1, 1) + " mm");

        fill(SOFT_INK);
        textSize(11);
        text("all clocks share this scale, so days compare at a glance", left, cardTop + 618);
        text("a 0 mm hour stays inside the disc", left, cardTop + 633);
    }

    void colourRow(float rowLeft, float rowRight, float rowTop, color colour, String stateText, String amountText) {
        filledDot(rowLeft + 6, rowTop + 6, 13, colour);
        rowText(rowLeft, rowRight, rowTop, stateText, amountText);
        }

        // The dry-day mark is a ring, so it gets an outline where the other rows get a dot.
        void ringRow(float rowLeft, float rowRight, float rowTop, color colour, String stateText, String amountText) {
            noFill();
            stroke(colour);
            strokeWeight(2);
            ellipse(rowLeft + 6, rowTop + 6, 13, 13);
            noStroke();
            rowText(rowLeft, rowRight, rowTop, stateText, amountText);
        }

        void rowText(float rowLeft, float rowRight, float rowTop, String stateText,
                    String amountText) {
            fill(INK);
            textAlign(LEFT, TOP);
            textSize(11);
            text(stateText, rowLeft + 20, rowTop);

            fill(SOFT_INK);
            textAlign(RIGHT, TOP);
            text(amountText, rowRight, rowTop);

            textAlign(LEFT, TOP);   // the next block depends on it
        }

        // One sample clock plus its millimetre caption underneath.
        void drawSample(DayClock sampleClock, float centreX, float rowTop, String captionText) {
            sampleClock.place(centreX, rowTop, 30, sharedMaxRainMm);
            sampleClock.render(false, -1);

            textAlign(CENTER, TOP);
            textSize(10);
            fill(SOFT_INK);
            text(captionText, centreX, rowTop + 34);

            textAlign(LEFT, TOP);
        }

}
