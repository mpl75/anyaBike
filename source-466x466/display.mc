using Toybox.Graphics as Gfx;

class Display {
	var compasOffset = 154;
	var sunsetX = 75;
	var distShift = 62;
	var offsetBattery = 158;
	var tempSunsetShift = 21;
	var halfShift = -67;
	var x2Offset = 41;
	var hrOffset = 34;
	var topShift = 46;
	var spdUnitTextOffset = 87;
	var arcPenWidth = 21;
	// scale of GPS and battery indicators
	var iconScale = 1.4;
	// font of temperature/sunset at the bottom, null = custom small font
	var bottomFont = Gfx.FONT_TINY;
}
