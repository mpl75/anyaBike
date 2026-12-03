using Toybox.Graphics as Gfx;

class Display {
	var compasOffset = 105;
	var sunsetX = 60;
	var distShift = 57;
	var offsetBattery = 125;
	var tempSunsetShift = 14;
	var halfShift = -50;
	var x2Offset = 40;
	var hrOffset = 31;
	var topShift = 40;
	var spdUnitTextOffset = 65;
	var arcPenWidth = 15;
	// scale of GPS and battery indicators
	var iconScale = 1.4;
	// font of temperature/sunset at the bottom, null = custom small font
	var bottomFont = Gfx.FONT_TINY;
}
