using Toybox.Graphics as Gfx;

class Display {
	var compasOffset = 150;
	var sunsetX = 73;
	var distShift = 60;
	var offsetBattery = 154;
	var tempSunsetShift = 20;
	var halfShift = -65;
	var x2Offset = 40;
	var hrOffset = 33;
	var topShift = 45;
	var spdUnitTextOffset = 85;
	var arcPenWidth = 20;
	// scale of GPS and battery indicators
	var iconScale = 1.4;
	// font of temperature/sunset at the bottom, null = custom small font
	var bottomFont = Gfx.FONT_TINY;
}
