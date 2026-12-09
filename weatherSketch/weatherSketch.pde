import processing.data.Table; // allows me to read an entire table/csv
import processing.data.TableRow; // lets me focus on a speciifc row within csv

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



void setup() {
    size(1440, 900);
    smooth(4); // gives clean arcs instead of sharp corners for rectangles
    sketchPallete();

    // checking if parsing of data worked or not and printing to terminal
    println("[summary data] days=" + days.size()
  + "  loggedHours=" + totalLoggedHours
  + "  heaviestHour=" + nf(sharedMaxRainMm, 1, 1) + "mm"
  + "  skippedRows=" + skippedRows);

}

void draw() {
    background(PAPER);
}