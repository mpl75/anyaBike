using Toybox.Graphics as Gfx;

class Display {
	var compasOffset = 55;
	var sunsetX = 42;
	var distShift = 24;
	var offsetBattery = 89;
	var tempSunsetShift = 2;
	var halfShift = -40;
	var x2Offset = 16;
	var hrOffset = 24;
	var topShift = 30;
	var spdUnitTextOffset = 42;
	var arcPenWidth = 10;
	// scale of GPS and battery indicators
	var iconScale = 1.3;
	// font of temperature/sunset at the bottom, null = custom small font
	var bottomFont = Gfx.FONT_TINY;
}
