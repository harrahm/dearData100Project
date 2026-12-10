import processing.data.Table; // allows me to read an entire table/csv
import processing.data.TableRow; // lets me focus on a speciifc row within csv

final float SHEET_WIDTH = 1440;

color PAPER, INK, SOFT_INK, OUTLINE, ASLEEP, NO_RAIN,
      RAIN_LIGHT, RAIN_MOD, RAIN_HEAVY, DRY_RED;

void sketchPallete() {
    // supposed to use caps for vars that are constants
    PAPER      = color(247, 244, 238);
    INK        = color(38, 38, 38);
    SOFT_INK   = color(122, 117, 110);
    OUTLINE   = color(213, 206, 195);
    ASLEEP     = color(26, 26, 28);
    NO_RAIN    = color(216, 208, 195);
    RAIN_LIGHT = color(130, 182, 214);
    RAIN_MOD   = color(52, 128, 182);
    RAIN_HEAVY = color(16, 66, 122);
    DRY_RED    = color(198, 62, 48);
}

// CSV columns
final int COLUMN_DAY = 0; // tells the program to read the 'Day' cell from 1st column 
final int COLUMN_MONTH = 1;
final int COLUMN_HOUR = 2;
final int COLUMN_RAIN_MILLIMETRES = 4;
final int COLUMN_INTENSITY = 6;

// Hour states shared by DayClock and the key.
final int HOUR_ASLEEP  = 0;
final int HOUR_NO_RAIN = 1;
final int HOUR_RAIN    = 2;

// clock shapes
final float CLOCK_RADIUS = 46;   // furthest a spike may reach
final int GRID_COLUMNS = 7;    // one clock per weekday column
final float GRID_LEFT_EDGE = 60;
final float FIRST_CLOCK_ROW_CENTRE = 178;  // clear of the header
final float CLOCK_COLUMN_SPACING = 135;
final float CLOCK_ROW_SPACING = 128;

DayClock hoveredDay = null;
int hoveredHour = -1;

Legend legend;

final float MINIMUM_SHEET_SCALE     = 0.7f;   // below this the 9 px dates blur
final float SCREEN_WIDTH_ALLOWANCE  = 32;     // window borders
final float SCREEN_HEIGHT_ALLOWANCE = 88;     // title bar + taskbar

float windowScale = 1.0f;
float sheetOffsetX = 0, sheetOffsetY = 0;
float mouseSheetX = 0, mouseSheetY = 0;       // mouse in sheet coordinates

float fitScale(float heightToFit) {
    float widthFit  = (displayWidth - SCREEN_WIDTH_ALLOWANCE) / SHEET_WIDTH;
    float heightFit = (displayHeight - SCREEN_HEIGHT_ALLOWANCE) / heightToFit;
    return Math.min(widthFit, heightFit);
}

float scaleForSheetHeight(float heightToFit) {
    float fitValue = fitScale(heightToFit);
    if (fitValue >= MINIMUM_SHEET_SCALE) return constrain(fitValue, MINIMUM_SHEET_SCALE, 1.0f);
    return constrain((displayWidth - SCREEN_WIDTH_ALLOWANCE) / SHEET_WIDTH, MINIMUM_SHEET_SCALE, 1.0f);
}

int windowWidthFor() {
    return min(round(SHEET_WIDTH * windowScale), round(displayWidth - SCREEN_WIDTH_ALLOWANCE));
}

int windowHeightFor(float heightToFit) {
    if (fitScale(heightToFit) >= MINIMUM_SHEET_SCALE) return round(heightToFit * windowScale);
    return round(displayHeight - SCREEN_HEIGHT_ALLOWANCE);
}

void fitWindow() {
    windowScale = scaleForSheetHeight(sheetHeight);
    resizeWindow(windowWidthFor(), windowHeightFor(sheetHeight));
    updateScrollBounds();
}

// surface is the PSurface that size() created, so resizing it resizes the
// window; setup() is the only caller, and by then it always exists.
void resizeWindow(int windowWidth, int windowHeight) {
    surface.setSize(windowWidth, windowHeight);
}

void updateScrollBounds() {
    float visibleWidth  = width / windowScale;
    float visibleHeight = height / windowScale;

    if (SHEET_WIDTH <= visibleWidth) sheetOffsetX = (SHEET_WIDTH - visibleWidth) * 0.5f;
    else sheetOffsetX = constrain(sheetOffsetX, 0, SHEET_WIDTH - visibleWidth);

    if (sheetHeight <= visibleHeight) sheetOffsetY = (sheetHeight - visibleHeight) * 0.5f;
    else sheetOffsetY = constrain(sheetOffsetY, 0, sheetHeight - visibleHeight);
}



// pulling data from csv and putting it into a list
ArrayList<DayClock> days = new ArrayList<DayClock>();

float sharedMaxRainMm = 5.0f; //heaviest recorded rain recorded in my data so far
int totalLoggedHours = 0; // sum of recorded hours across all days in the csv
int skippedRows = 0;
String loadErrorMessage = "";

// instead of using size() im controlling the size of the window through variables which can shrink and expand depending on how much data has been collected.
float sheetHeight = 900; //sheet grows w the number of days

void layoutDays() {
    for (int index = 0; index < days.size(); index++) {
        int column = index % GRID_COLUMNS;
        int row = index / GRID_COLUMNS;
        float clockCentreX = GRID_LEFT_EDGE + CLOCK_RADIUS + 3 + CLOCK_COLUMN_SPACING * column;
        float clockCentreY = FIRST_CLOCK_ROW_CENTRE + CLOCK_ROW_SPACING * row;
        days.get(index).place(clockCentreX, clockCentreY, CLOCK_RADIUS, sharedMaxRainMm);
    }

    // another week = another row of clocks.
    int rows = Math.max(1, (int) Math.ceil(days.size() / (float) GRID_COLUMNS));
    sheetHeight = Math.max(900.0f, FIRST_CLOCK_ROW_CENTRE + (rows - 1) * CLOCK_ROW_SPACING + CLOCK_RADIUS + 54);
}

void loadDays() {
    Table table = null;
    try {
        table = loadTable("weatherData.csv", "header");
    }
    catch (Exception e) {
        println("[summary of data] loadTable failed: "+ e.getMessage());
    }

    // this check covers any failures so that a throw leaves the table null and 
    // so does an empty or missing file

    if (table == null) {
        loadErrorMessage = "Couldn't open weatherData.csv";
        return;
    }

    DayClock current = null;

    for (int index = 0; index < table.getRowCount(); index++) {
        TableRow row = table.getRow(index);

        // every row is a logged hour. each of the three numbers is read as
        // an int from its own column

        int day = integerOr(cellText(row, COLUMN_DAY), -1); // integerOr() converts the parsed csv data into int, if it doesnt find anything it returns -1 instead of crashing the sketch
        int month = integerOr(cellText(row, COLUMN_MONTH), -1);
        int hour = integerOr(cellText(row, COLUMN_HOUR), -1);

        if (day < 1 || day > 31 || month < 1 || month > 12 || hour < 0 || hour > 23){
            skippedRows++;
            continue;
        }

        // the hours of one day arriv etogether, so a day/month that differs
        // from the last row starts to draw a new clock
        if (current == null || day != current.day || month != current.month) {
            current = new DayClock(day, month);
            days.add(current);
        }

        //missing numbers dont crash the sketch like - or empty cell
        // trated like logged hour with no rain instead of gap
        float rainMm = numberOrNaN(cellText(row, COLUMN_RAIN_MILLIMETRES));
        if (Float.isNaN(rainMm)) {
            rainMm = 0;
            skippedRows++;
        }

        current.setHour(hour, rainMm, cellText(row, COLUMN_INTENSITY));
        totalLoggedHours++;

    }

    // to vary the scale of each clock depending on the max recorded rainfall
    sharedMaxRainMm = 1.0f;

    for (int index = 0; index < days.size(); index++) {
        DayClock day = days.get(index);
        day.compute(); //reads the 24 hour slots of one day and fills in that day's summary fields.
        if (day.heaviestHourRainMm > sharedMaxRainMm) {
            sharedMaxRainMm = day.heaviestHourRainMm;
        }
    }
}

// Row lengths vary in the sheet, so the column index is checked first.
String cellText(TableRow row, int column) {
    if (row == null || column < 0 || column >= row.getColumnCount()) return "";
    String cellValue = row.getString(column);
    if (cellValue == null) return "";
    return cellValue.trim();
}

// An empty or non-numeric cell becomes NaN: never an exception.
float numberOrNaN(String cellValue) {
    if (cellValue == null) return Float.NaN;
    String trimmed = cellValue.trim();
    if (trimmed.length() == 0) return Float.NaN;
    try { return Float.parseFloat(trimmed); }
    catch (Exception e) { return Float.NaN; }
}

// A whole number from a cell, or the fallback when the cell is empty or
// not a number. 
int integerOr(String cellValue, int fallback) {
  if (cellValue == null || cellValue.length() == 0) return fallback;
  try { return Integer.parseInt(cellValue); }
  catch (Exception e) { return fallback; }
}

void updateHover() {
    hoveredDay = null;
    hoveredHour = -1;
    for (int index = 0; index < days.size(); index++) {
        DayClock day = days.get(index);
        if (!day.isUnderMouse()) continue;
        hoveredDay = day;
        hoveredHour = day.hourUnderMouse();
        return;     // clocks never overlap: the first hit is the only hit
    }
}

void keyPressed() {
    if (key == 'l' || key == 'L') {
        legend.visible = !legend.visible;
        return;
    }

    if (key != CODED) return;
    float panStep = 60.0f / windowScale;
    if (keyCode == UP) sheetOffsetY -= panStep;
    else if (keyCode == DOWN) sheetOffsetY += panStep;
    updateScrollBounds();
}

void drawTitle() { //header
    textAlign(LEFT, TOP);

    fill(INK);
    textSize(21);
    text("LONDON, HOURLY RAIN", 60, 34);

    fill(SOFT_INK);
    textSize(12);
    if (days.size() > 0) {
        String dateText = days.get(0).fullDate() + "  -  " + days.get(days.size() - 1).fullDate();
        text(dateText
        + "   |   " + days.size() + " days"
        + "   |   " + totalLoggedHours + " logged hours"
        + "   |   " + dryDayCount + " dry days"
        + "   |   " + (days.size() - dryDayCount) + " rainy days"
        + "   |   heaviest hour " + nf(sharedMaxRainMm, 1, 1) + " mm", 60, 64);
    }

    drawTallyRow(60, 84);
}

int dryDayCount = 0, awakeNoRainHourCount = 0, lightRainHourCount = 0,
    moderateRainHourCount = 0, heavyRainHourCount = 0, asleepHourCount = 0;

void tallyHours() {
    dryDayCount = awakeNoRainHourCount = lightRainHourCount = 0;
    moderateRainHourCount = heavyRainHourCount = asleepHourCount = 0;

    for (int index = 0; index < days.size(); index++) {
        DayClock day = days.get(index);
        if (day.dryDay) dryDayCount++;

        for (int hour = 0; hour < 24; hour++) {
            if (!day.isLogged(hour)) { asleepHourCount++; continue; }
            if (day.rainMmAt(hour) <= 0) { awakeNoRainHourCount++; continue; }

            String intensityWord = day.intensityWordAt(hour).toLowerCase();
            if (intensityWord.equals("heavy")) heavyRainHourCount++;
            else if (intensityWord.equals("moderate")) moderateRainHourCount++;
            else lightRainHourCount++;
        }
    }
}

void drawTallyRow(float left, float rowTop) {
    textAlign(LEFT, TOP);
    textSize(11);
    noStroke();

    float itemLeft = left;
    itemLeft = tallyItem(itemLeft, rowTop, NO_RAIN,    "awake, no rain", awakeNoRainHourCount + " h");
    itemLeft = tallyItem(itemLeft, rowTop, RAIN_LIGHT, "light rain",     lightRainHourCount + " h");
    itemLeft = tallyItem(itemLeft, rowTop, RAIN_MOD,   "moderate rain",  moderateRainHourCount + " h");
    itemLeft = tallyItem(itemLeft, rowTop, RAIN_HEAVY, "heavy rain",     heavyRainHourCount > 0 ? heavyRainHourCount + " h" : "none logged");
    tallyItem(itemLeft, rowTop, ASLEEP, "asleep", asleepHourCount + " h");
}

float tallyItem(float left, float rowTop, color colour, String stateText, String countText) {
    filledDot(left + 4, rowTop + 6, 9, colour);

    float labelLeft = left + 13;
    fill(SOFT_INK);
    text(stateText, labelLeft, rowTop);

    float countLeft = labelLeft + textWidth(stateText) + 4;
    fill(INK);
    text(countText, countLeft, rowTop);
    return countLeft + textWidth(countText) + 20;   // 20 px of air
}

// A colour dot: solid centre, hairline rim, so a pale fill still reads on paper.
void filledDot(float centreX, float centreY, float diameter, color colour) {
  noStroke();
  fill(colour);
  ellipse(centreX, centreY, diameter, diameter);
  stroke(OUTLINE);
  strokeWeight(1);
  noFill();
  ellipse(centreX, centreY, diameter, diameter);
  noStroke();
}

// A rounded card: body, then edge. Pass the body colour as the edge colour
// when the card needs no visible outline.
void cardPanel(float left, float top, float width, float height, float cornerRadius,
               color bodyColour, color edgeColour, float edgeThickness) {
    noStroke();
    fill(bodyColour);
    rect(left, top, width, height, cornerRadius);
    noFill();
    stroke(edgeColour);
    strokeWeight(edgeThickness);
    rect(left, top, width, height, cornerRadius);
    noStroke();
}

// The widest line of a list at the given text size, from index firstLine.
float widestLine(ArrayList<String> lines, int firstLine, float pixelTextSize) {
    textSize(pixelTextSize);
    float widest = 0;
    for (int index = firstLine; index < lines.size(); index++) {
        widest = max(widest, textWidth(lines.get(index)));
    }
    return widest;
}

// Draws lines downwards, one every lineHeight px; returns the next y.
float textLines(ArrayList<String> lines, int firstLine, float left, float top, float lineHeight) {
    textAlign(LEFT, TOP);
    for (int index = firstLine; index < lines.size(); index++) {
        text(lines.get(index), left, top);
        top += lineHeight;
    }
    return top;
}

void drawInteractionCard() {
    float cardLeft = legend.cardLeft;
    float cardTop = 40;
    float cardWidth = legend.cardWidth;
    float cardHeight = 116;
    float left = cardLeft + 20;

    noStroke();
    cardPanel(cardLeft, cardTop, cardWidth, cardHeight, 10, INK, INK, 1);

    fill(250, 246, 238);
    textSize(12);
    textAlign(LEFT, TOP);
    text("HOW TO INTERACT", left, cardTop + 12);

    noStroke();
    fill(236, 231, 222);
    textSize(11);
    text("hover a circle: date, total rain, peak hour", left, cardTop + 40);
    text("hover a wedge: that hour's mm and category",  left, cardTop + 56);
    text("arrow keys: pan the sheet", left, cardTop + 72);

    // L drawn as a little key cap, so the shortcut reads as a key press.
    cardPanel(left, cardTop + 90, 18, 16, 4, color(255, 255, 255, 26), color(255, 255, 255, 90), 1);
    fill(250, 246, 238);
    textAlign(CENTER, CENTER);
    textSize(10);
    text("L", left + 9, cardTop + 98);

    fill(168, 162, 152);
    textAlign(LEFT, CENTER);
    text("hides or shows the key", left + 28, cardTop + 98);

    textAlign(LEFT, TOP);   // leave the alignment the rest of the sheet expects
}

void drawHoverCard() {
    if (hoveredDay == null) return;
    DayClock day = hoveredDay;

    ArrayList<String> dayLines = new ArrayList<String>();
    dayLines.add(day.fullDate());
    dayLines.add("logged " + day.loggedHours + " of 24 hours");

    if (day.dryDay) {
        dayLines.add("dry day - not a drop while awake");

    } else {
        dayLines.add("rain " + nf(day.totalRainMm, 1, 1) + " mm over "
        + day.rainyHourCount() + " wet hours");

        if (day.heaviestHour >= 0) {
            dayLines.add("heaviest " + clockLabel(day.heaviestHour) + " - " + nf(day.heaviestHourRainMm, 1, 1) + " mm");
        }
    }

    ArrayList<String> hourLines = new ArrayList<String>();

    if (hoveredHour >= 0) {
        if (day.isLogged(hoveredHour)) {
            String intensityWord = day.intensityWordAt(hoveredHour);

            if (intensityWord.length() == 0) intensityWord = "no label";

            String hourLine = clockLabel(hoveredHour) + "  -  " + nf(day.rainMmAt(hoveredHour), 1, 1) + " mm, "
               + intensityWord.toLowerCase();
            
               hourLines.add(hourLine);
        } else {
            hourLines.add(clockLabel(hoveredHour) + "  -  asleep / not logged");
        }
    }

    // Size the card to its longest line, measured after setting textSize.
    float padding = 12;
    float widestWidth = widestLine(dayLines, 0, 13);
    widestWidth = max(widestWidth, widestLine(dayLines, 1, 12));
    widestWidth = max(widestWidth, widestLine(hourLines, 0, 12));

    float cardWidth  = widestWidth + padding * 2 + 4;
    float cardHeight = padding * 2 + 18 + (dayLines.size() - 1) * 15;
    if (hourLines.size() > 0) cardHeight += 12 + hourLines.size() * 15;

    // Prefer the right of the clock, flip left near the edge or when the key
    // is showing: the card must never cover the legend.
    float cardRightLimit = legend.visible ? legend.cardLeft - 12 : SHEET_WIDTH - 16;
    float cardLeft = day.centreX + day.outerRadius + 16;

    if (cardLeft + cardWidth > cardRightLimit) {
        cardLeft = day.centreX - day.outerRadius - 16 - cardWidth;
    }

    cardLeft = constrain(cardLeft, 16, max(16, cardRightLimit - cardWidth));
    float cardTop = constrain(day.centreY - cardHeight * 0.5f, 108, sheetHeight - cardHeight - 16);

    cardPanel(cardLeft, cardTop, cardWidth, cardHeight, 8, color(255, 252, 246, 246), INK, 1);

    float textLeft = cardLeft + padding;
    float lineTop  = cardTop + padding;

    // The date is a size larger, so it is drawn before the shared line stack.
    fill(INK);
    textSize(13);
    textAlign(LEFT, TOP);
    text(dayLines.get(0), textLeft, lineTop);
    lineTop += 18;

    fill(SOFT_INK);
    textSize(12);
    lineTop = textLines(dayLines, 1, textLeft, lineTop, 15);

    if (hourLines.size() > 0) {
        lineTop += 4;
        stroke(OUTLINE);
        strokeWeight(1);
        line(textLeft, lineTop, cardLeft + cardWidth - padding, lineTop);
        lineTop += 8;
        fill(INK);
        textLines(hourLines, 0, textLeft, lineTop, 15);
    }
}

String clockLabel(int hour) {
    return nf(hour, 2) + ":00";   // the CSV stores the hour as 9; the card prints 09:00
}

// in event that csv cannot be loaded
void drawLoadError() {
    textAlign(CENTER, CENTER);
    fill(INK);
    textSize(18);
    text(loadErrorMessage, SHEET_WIDTH * 0.5f, sheetHeight * 0.5f - 18);
    fill(SOFT_INK);
    textSize(13);
    text("The CSV must sit inside the sketch folder: weatherSketch/data/weatherData.csv",
        SHEET_WIDTH * 0.5f, sheetHeight * 0.5f + 14);
}

void setup() {
    size(1440, 900);
    smooth(4); // gives clean arcs instead of sharp corners for rectangles
    sketchPallete();

    loadDays();
    tallyHours();

    layoutDays();
    fitWindow(); // resize now that day count is known

    legend = new Legend();
    legend.prepare(days);


    // checking if parsing of data worked or not and printing to terminal
    println("[summary data] days=" + days.size()
  + "  loggedHours=" + totalLoggedHours
  + "  heaviestHour=" + nf(sharedMaxRainMm, 1, 1) + "mm"
  + "  skippedRows=" + skippedRows);

}

void draw() {
    mouseSheetX = sheetOffsetX + mouseX / windowScale;
    mouseSheetY = sheetOffsetY + mouseY / windowScale;
    
    background(PAPER);

    pushMatrix();
    scale(windowScale);
    translate(-sheetOffsetX, -sheetOffsetY);

    if (loadErrorMessage.length() > 0) {
        drawLoadError();
    } else {
        updateHover();
        drawTitle();
        drawInteractionCard();

        for (int index = 0; index < days.size(); index++) {
            DayClock day = days.get(index);
            boolean isHovered = (day == hoveredDay);
            day.render(isHovered, isHovered ? hoveredHour : -1);
        }

        legend.render();
        drawHoverCard();
    }

  popMatrix();
}