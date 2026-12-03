using Toybox.Graphics as Gfx;

class Display {
	var compasOffset = 34;
	var sunsetX = 35;
	var distShift = 20;
	var offsetBattery = 80;
	var tempSunsetShift = 2;
	var halfShift = -40;
	var x2Offset = 16;
	var hrOffset = 24;
	var topShift = 30;
	var spdUnitTextOffset = 36;
	var arcPenWidth = 10;
	// scale of GPS and battery indicators
	var iconScale = 1.0;
	// font of temperature/sunset at the bottom, null = custom small font
	var bottomFont = null;
}
