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
        for (int hour = 0; hour < 24; hour++) sample.setHour(hour, 0, Float.NaN, "None");
        // No intensity word: DayClock shades this hour from its amount, using the
        // very rule the key prints beside it.
        sample.setHour(0, rainAmountMm, Float.NaN, "");
        return computedForKey(sample);
    }

    DayClock computedForKey(DayClock clock) {
        clock.compute();
        clock.dateLabelVisible = false;   // the key prints its own caption
        return clock;
    }

    // drawing
}
