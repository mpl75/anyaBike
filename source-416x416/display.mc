using Toybox.Graphics as Gfx;

class Display {
	var compasOffset = 132;
	var sunsetX = 73;
	var distShift = 63;
	var offsetBattery = 150;
	var tempSunsetShift = 17;
	var halfShift = -65;
	var x2Offset = 40;
	var hrOffset = 30;
	var topShift = 45;
	var spdUnitTextOffset = 80;
	var arcPenWidth = 20;
	// scale of GPS and battery indicators
	var iconScale = 1.4;
	// font of temperature/sunset at the bottom, null = custom small font
	var bottomFont = Gfx.FONT_TINY;
}
