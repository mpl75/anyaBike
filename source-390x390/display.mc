using Toybox.Graphics as Gfx;

class Display {
	var compasOffset = 120;
	var sunsetX = 63;
	var distShift = 57;
	var offsetBattery = 140;
	var tempSunsetShift = 14;
	var halfShift = -55;
	var x2Offset = 40;
	var hrOffset = 31;
	var topShift = 45;
	var spdUnitTextOffset = 65;
	var arcPenWidth = 20;
	// scale of GPS and battery indicators
	var iconScale = 1.4;
	// font of temperature/sunset at the bottom, null = custom small font
	var bottomFont = Gfx.FONT_TINY;
}
