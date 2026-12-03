using Toybox.Graphics as Gfx;

class Display {
	var compasOffset = 65;
	var sunsetX = 50;
	var distShift = 32;
	var offsetBattery = 89;
	var tempSunsetShift = 2;
	var halfShift = -40;
	var x2Offset = 16;
	var hrOffset = 24;
	var topShift = 30;
	var spdUnitTextOffset = 46;
	var arcPenWidth = 10;
	// scale of GPS and battery indicators
	var iconScale = 1.3;
	// font of temperature/sunset at the bottom, null = custom small font
	var bottomFont = Gfx.FONT_TINY;
}
