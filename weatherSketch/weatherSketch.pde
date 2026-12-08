import processing.data.Table; // allows me to read an entire table/csv
import processing.data.TableRow; // lets me focus on a speciifc row within csv

color PAPER, INK, SOFT_INK, OUTLINE, ASLEEP, NO_RAIN,
      RAIN_LIGHT, RAIN_MOD, RAIN_HEAVY, DRY_RED;

void sketchPallete() {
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

void setup() {
    size(1440, 900);
    smooth(4); // gives clean arcs instead of sharp corners for rectangles
    sketchPallete();
}

void draw() {
    background(PAPER);
}