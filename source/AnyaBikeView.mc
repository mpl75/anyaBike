using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.UserProfile;
using Toybox.SensorHistory;
using Toybox.System;

(:typecheck(false))
class AnyaBikeView extends Ui.DataField {
	hidden var display;
	var GPSaccuracy,
		sunset,
		temperature,
		altitude,
		averageCadence,
		averageSpeed,
		currentHeading,
		currentHeartRate,
		currentCadence,
		currentSpeed,
		elapsedDistance,
		elapsedTime,
		maxCadence,
		maxSpeed,
		timerTime,
		totalAscent,
		currentPower;
	var compass;
	var font, fontsport;
	var bgColor, txtColor, lineColor;
	var slope;
	var tempUnitText;
	// next sun event shown at the bottom: true = sunrise, false = sunset
	var sunRise = false;
	hidden var sunCalcAt = 0;
	hidden var tempAt = 0;

	var zoneInfo;
	var restingHR, sporttype;

	hidden var gradeUsePressure = false;
	// Fast gradient: least-squares slope of altitude over the last 50 m.
	// A point is stored after every 2.5 m, so 21 points always cover 50 m.
	// Chosen by comparing algorithms on recorded Edge 1040 / FR970 rides.
	hidden var gDist, gAlt;
	hidden var gHead = -1;
	// Current pressure from API
	hidden var pressure = 0.0f;

	hidden var sumAlt, countAlt, lastTM, lastDoneTM, memoryAlt;
	function computeGrade() {
    try{
      var gradeUseOld = Application.Properties.getValue("gradeUseOld");
      if (gradeUseOld) {
        sumAlt += altitude;
        countAlt++;
        var fullTM = elapsedDistance * 100;
        var curTM = fullTM.toNumber() % 10;
        var curDoneTM = fullTM / 10;
        curDoneTM = curDoneTM.toNumber();
        if (lastDoneTM == null) {
          lastDoneTM = curDoneTM;
        }
        if (curTM > lastTM || curDoneTM > lastDoneTM) {
          var curAlt = sumAlt / countAlt;
          var prevAlt = memoryAlt[curTM];
          if (prevAlt != null) {
            slope = curAlt - prevAlt;
          }
          while (lastTM < curTM || lastDoneTM < curDoneTM) {
            lastTM++;
            if (lastTM >= 10) {
              lastTM = 0;
              lastDoneTM++;
            }
            memoryAlt[lastTM] = curAlt;
          }

          lastTM = curTM;
          lastDoneTM = curDoneTM;
          sumAlt = 0;
          countAlt = 0;
        }
        return slope;
      }else{
        return computeGradeNew();
      }
    }catch(ex){
      System.println(ex);
      return 0;
    }
	}

	function computeGradeNew() {
		if (gDist == null) {
			gDist = new [21];
			gAlt = new [21];
		}
		var d = elapsedDistance * 1000;
		if (gHead >= 0 && d - gDist[gHead] < 2.5) {
			return slope;
		}
		gHead = (gHead + 1) % 21;
		gDist[gHead] = d;
		// pressure gives relative altitude via the barometric formula
		gAlt[gHead] = gradeUsePressure && pressure > 0 ? -8434.15 * Math.ln(pressure) : altitude;

		// regression relative to the newest point (keeps float precision)
		var n = 0, sx = 0.0, sy = 0.0, sxx = 0.0, sxy = 0.0, span = 0.0;
		for (var i = 0; i < 21; i++) {
			if (gDist[i] == null) {
				continue;
			}
			var x = gDist[i] - d;
			if (x < -50) {
				continue;
			}
			var y = gAlt[i] - gAlt[gHead];
			n++;
			sx += x;
			sy += y;
			sxx += x * x;
			sxy += x * y;
			if (x < span) {
				span = x;
			}
		}
		var den = n * sxx - sx * sx;
		if (n >= 3 && den > 0 && span <= -25) {
			return 100 * (n * sxy - sx * sy) / den;
		}
		return slope;
	}

	function initialize() {
		DataField.initialize();

		display = new Display();

		altitude = 0.0f;
		averageCadence = 0.0f;
		averageSpeed = 0.0f;
		currentCadence = 0;
		currentPower = 0;
		currentHeading = null;
		currentHeartRate = null;
		currentSpeed = 0.0f;
		elapsedDistance = 0.0f;
		elapsedTime = 0.0f;
		maxCadence = 0.0f;
		maxSpeed = 0.0f;
		timerTime = 0.0f;
		totalAscent = 0.0f;

		GPSaccuracy = 0;
		sunset = null;

		compass = 0;
		slope = 0;
		sumAlt = 0;
		countAlt = 0;
		lastTM = -1;
		lastDoneTM = null;
		memoryAlt = new [10];
		for (var i = 0; i < 10; i++) {
			memoryAlt[i] = null;
		}

		font = Ui.loadResource(Rez.Fonts.text);
		fontsport = Ui.loadResource(Rez.Fonts.sport);

		sporttype = UserProfile.getCurrentSport();
		zoneInfo = UserProfile.getHeartRateZones(sporttype);
		var profile = UserProfile.getProfile();
		restingHR = profile.restingHeartRate;
		if (Activity has :getProfileInfo) {
			var profileInfo = Activity.getProfileInfo();
			sporttype = profileInfo.sport;
		}
	}

	// Set your layout here. Anytime the size of obscurity of
	// the draw context is changed this will be called.
	function onLayout(dc) {
		return;
	}

	// The given info object contains all the current workout information.
	// Calculate a value and save it locally in this method.
	// Note that compute() and onUpdate() are asynchronous, and there is no
	// guarantee that compute() will be called before onUpdate().
	function compute(info) {
		// fields can be missing on some devices (has), missing values count as zero
		if (info has :altitude) {
			altitude = nz(info.altitude).toFloat();
		}
		if (info has :ambientPressure) {
			pressure = nz(info.ambientPressure).toFloat();
			if (pressure > 0) {
				gradeUsePressure = Application.Properties.getValue("gradeUsePressure");
			}
		}
		if (info has :currentPower) {
			currentPower = nz(info.currentPower);
		}
		if (info has :averageCadence) {
			averageCadence = nz(info.averageCadence);
		}
		if (info has :averageSpeed) {
			averageSpeed = nz(info.averageSpeed) * 3.6;
		}
		if (info has :currentHeading) {
			currentHeading = info.currentHeading;
			if (currentHeading != null) {
				currentHeading *= 180 / 3.1415926;
				if (currentHeading < 0) {
					currentHeading += 360;
				}
			}
		}
		if (info has :currentHeartRate) {
			currentHeartRate = info.currentHeartRate;
		}
		if (info has :currentLocationAccuracy) {
			GPSaccuracy = nz(info.currentLocationAccuracy);
		}
		if (info has :currentCadence) {
			currentCadence = info.currentCadence;
		}
		if (info has :currentSpeed) {
			currentSpeed = nz(info.currentSpeed) * 3.6;
		}
		if (info has :elapsedDistance) {
			elapsedDistance = nz(info.elapsedDistance) / 1000;
		}
		if (info has :elapsedTime) {
			elapsedTime = nz(info.elapsedTime) / 1000;
		}
		if (info has :maxCadence) {
			maxCadence = nz(info.maxCadence);
		}
		if (info has :maxSpeed) {
			maxSpeed = nz(info.maxSpeed) * 3.6;
		}
		if (info has :timerTime) {
			timerTime = nz(info.timerTime) / 1000;
		}
		if (info has :totalAscent) {
			totalAscent = nz(info.totalAscent).toFloat();
		}

		// temperature source: 0 = watch sensor, 1 = weather forecast, 2 = off
		var tempSource = prop("tempSource");
		if (tempSource == 2) {
			temperature = null;
		} else if (tempSource == 1) {
			// forecast changes slowly: read it once a minute, retry sooner if missing
			var t = Time.now().value();
			if (t >= tempAt) {
				temperature = forecastTemp();
				tempAt = t + (temperature == null ? 5 : 60);
			}
		} else {
			tempAt = 0;
			var t = sensorTemp();
			if (t != null) {
				temperature = t;
			}
		}

		slope = computeGrade();
		// altitude jumps (e.g. first GPS fix) would show nonsense like 500 %
		if (slope > 50) {
			slope = 50;
		} else if (slope < -50) {
			slope = -50;
		}

		// Next sun event: today's sunrise before dawn, today's sunset during the
		// day, tomorrow's sunrise after dusk. Recalculated once a minute.
		// The API returns null when the sun doesn't rise/set (polar day/night).
		var loc = info.currentLocation;
		if (loc == null) {
			sunset = null;
			sunCalcAt = 0;
		} else {
			var now = Time.now().value();
			if (now >= sunCalcAt) {
				sunCalcAt = now + 60;
				var m = new Time.Moment(now);
				var ev = getSun(loc, m, false);
				sunRise = false;
				if (ev == null || now > ev.value()) {
					ev = getSun(loc, m.add(new Time.Duration(Gregorian.SECONDS_PER_DAY)), true);
					sunRise = true;
				} else {
					var rise = getSun(loc, m, true);
					if (rise != null && now < rise.value()) {
						ev = rise;
						sunRise = true;
					}
				}
				sunset = ev != null ? Gregorian.info(ev, Time.FORMAT_SHORT) : null;
			}
		}
	}

	function nz(v) {
		return v == null ? 0.0f : v;
	}

	// last sample of the watch's temperature sensor, null if none
	function sensorTemp() {
		if (Toybox has :SensorHistory && Toybox.SensorHistory has :getTemperatureHistory) {
			try {
				var s = Toybox.SensorHistory.getTemperatureHistory({ :period => 1 }).next();
				if (s != null && s.data != null) {
					return s.data.toFloat();
				}
			} catch (ex) {
				// some devices throw when the sensor is missing
			}
		}
		return null;
	}

	// current temperature from Garmin weather (synced from the phone), null if unknown
	(:newApi)
	function forecastTemp() {
		var c = Toybox.Weather.getCurrentConditions();
		return c != null && c.temperature != null ? c.temperature.toFloat() : null;
	}

	// no Weather API on these devices: keep using the sensor
	(:oldApi)
	function forecastTemp() {
		var t = sensorTemp();
		return t != null ? t : temperature;
	}

	(:newApi)
	function getSun(loc, moment, rise) {
		return rise ? Toybox.Weather.getSunrise(loc, moment) : Toybox.Weather.getSunset(loc, moment);
	}

	(:oldApi)
	function getSun(loc, moment, rise) {
		return SunCalc.event(moment, loc.toRadians(), rise);
	}

	function textWithIconOnCenter(dc, text, icon, unit, x, y, fnt, hShift) {
		var w = dc.getTextWidthInPixels(text, fnt).toDouble() / 2;
		w = w.toNumber();
		dc.drawText(x - w - 2, y + hShift, fontsport, icon, Gfx.TEXT_JUSTIFY_RIGHT);
		dc.drawText(x, y, fnt, text, Gfx.TEXT_JUSTIFY_CENTER);
		dc.drawText(x + w + 1, y + hShift, font, unit, Gfx.TEXT_JUSTIFY_LEFT);
	}

	// Settings added in a newer version are missing on watches whose stored
	// settings were not synced yet after the update: getValue then throws.
	function prop(key) {
		try {
			return Application.Properties.getValue(key);
		} catch (ex) {
			return null;
		}
	}

	// Numeric settings can come back as null or as a non-numeric string
	// (e.g. a field cleared in Garmin Connect); comparing with null crashes.
	function numberProp(key, def) {
		var v = prop(key);
		if (v != null && v has :toNumber) {
			v = v.toNumber();
		}
		return v != null ? v : def;
	}

	function formatTime(sec) {
		sec = sec.toLong();
		var h = (sec / 3600) % 24;
		var m = (sec / 60) % 60;
		var s = sec % 60;
		var text = "-:--";
		if (h > 0) {
			text = h.format("%d") + "." + m.format("%02d");
		} else {
			text = m.format("%d") + ":" + s.format("%02d");
		}
		return text;
	}

	// Display the value you computed here. This will be called
	// once a second when the data field is visible.
	function onUpdate(dc as Gfx.Dc) {
		var centerX = dc.getWidth() / 2;
		var centerY = dc.getHeight() / 2;
		var halfr = centerY - 4;
		var line1Y = centerY;
		var line2Y = (dc.getHeight() * 2) / 3;
		var line3Y = (dc.getHeight() * 5) / 6;
		var width = dc.getWidth();
		var height = dc.getHeight();

		// compute() and onUpdate() are not paired 1:1, so convert units into locals
		// instead of mutating the members (which would re-apply the conversion)
		var avgSpd = averageSpeed;
		var curSpd = currentSpeed;
		var maxSpd = maxSpeed;
		var alt = altitude;
		var ascent = totalAscent;
		var dist = elapsedDistance;
		var spdUnitText, altUnitText, distUnitText, curSpeed, clockTime;
		var slopeText, slopeIcon, slopeColor, slopeColorText, elapsedDistanceText;
		var fourDigitShift = false;
		var systemSettings = System.getDeviceSettings();
		if (systemSettings.paceUnits == System.UNIT_STATUTE) {
			spdUnitText = "mph";
			avgSpd /= 1.609344;
			curSpd /= 1.609344;
			maxSpd /= 1.609344;
		} else {
			spdUnitText = "km/h";
		}
		if (systemSettings.elevationUnits == System.UNIT_STATUTE) {
			altUnitText = "ft";
			alt *= 3.2808399;
			ascent *= 3.2808399;
		} else {
			altUnitText = "m";
		}
		if (systemSettings.distanceUnits == System.UNIT_STATUTE) {
			distUnitText = "mi";
			dist /= 1.609344;
		} else {
			distUnitText = "km";
		}
		// temperature is not refreshed by compute() when the sensor has no new sample,
		// so convert into a local to avoid re-applying °F conversion on every redraw
		var temp = temperature;
		if (temp != null) {
			if (systemSettings.temperatureUnits == System.UNIT_STATUTE) {
				tempUnitText = " °F";
				temp = (temp * 9) / 5 + 32;
			} else {
				tempUnitText = " °C";
			}
		}

		slopeText = "0";
		slopeIcon = " ";
		slopeColor = -1;
		bgColor = getBackgroundColor();
		if (bgColor == Gfx.COLOR_WHITE) {
			slopeColorText = Gfx.COLOR_BLACK;
		} else {
			slopeColorText = Gfx.COLOR_WHITE;
		}

		if (slope.abs() >= 10) {
			slopeText = slope.abs().format("%d");
		} else if (slope != 0) {
			slopeText = slope.abs().format("%.1f");
		}
		if (slope <= -5) {
			slopeIcon = "V";
			slopeColor = Gfx.COLOR_BLUE;
		} else if (slope < 0) {
			slopeIcon = "T";
			if (slope <= -2) {
				slopeColor = Gfx.COLOR_GREEN;
			}
		} else if (slope >= 5) {
			slopeIcon = "U";
			slopeColor = Gfx.COLOR_DK_RED;
			slopeColorText = Gfx.COLOR_WHITE;
		} else if (slope > 0) {
			slopeIcon = "S";
			if (slope >= 2) {
				slopeColor = Gfx.COLOR_ORANGE;
			}
		}

		if (dist >= 100) {
			elapsedDistanceText = dist.format("%.1f");
			fourDigitShift = true;
		} else if (dist >= 10) {
			elapsedDistanceText = dist.format("%.2f");
			fourDigitShift = true;
		} else {
			elapsedDistanceText = dist.format("%.2f");
		}

		clockTime = Gregorian.info(Time.now(), Time.FORMAT_SHORT);

		txtColor = Gfx.COLOR_BLACK;
		lineColor = Gfx.COLOR_LT_GRAY;
		if (bgColor == Gfx.COLOR_BLACK) {
			txtColor = Gfx.COLOR_WHITE;
			lineColor = Gfx.COLOR_DK_GRAY;
		}
		dc.setColor(txtColor, -1);
		dc.clear();

		var topSegment = Application.Properties.getValue("topSegment");

		var unitsTop = spdUnitText;
		if (topSegment == 1 || (topSegment == 3 && sporttype != 2)) {
			curSpeed = curSpd.format("%d");
			if (curSpd < 10 && curSpd >= 1) {
				curSpeed = curSpd.format("%.1f");
			}
		} else if (topSegment == 2) {
			unitsTop = "bpm";
			curSpeed = "0";
			if (currentHeartRate != null) {
				curSpeed = currentHeartRate.format("%d");
			}
		} else if (topSegment == 3 && sporttype == 2) {
			curSpeed = currentPower.format("%d");
			unitsTop = "W";
		}

		dc.drawText(
			centerX,
			centerY + display.halfShift,
			Gfx.FONT_NUMBER_THAI_HOT,
			curSpeed,
			Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER
		);
		dc.drawText(
			centerX + display.spdUnitTextOffset,
			centerY + display.halfShift - 34,
			font,
			unitsTop,
			Gfx.TEXT_JUSTIFY_LEFT
		);

		var mid = line2Y - centerY;
		var rightX = width - mid;
		var y2 = line2Y - 2;

		// altitude field, can be replaced by cadence/avg cadence/power
		var altSegment = Application.Properties.getValue("altSegment");
		var text;
		var icon = "X ";
		var unit = "";
		if (altSegment == 2 && averageCadence != null && averageCadence != 0) {
			text = averageCadence.format("%d");
		} else if (altSegment == 1 && currentCadence != null && currentCadence != 0) {
			text = currentCadence.format("%d");
			icon = "W ";
		} else if (altSegment == 3 && currentPower != null && currentPower != 0) {
			text = currentPower.format("%d");
			icon = "C ";
		} else {
			text = alt.format("%d");
			icon = "G";
			unit = altUnitText;
		}
		textWithIconOnCenter(dc, text, icon, unit, mid, centerY, Gfx.FONT_MEDIUM, 10);
		textWithIconOnCenter(dc, ascent.format("%d"), "H", altUnitText, rightX, centerY, Gfx.FONT_MEDIUM, 10);

		dc.setColor(txtColor, -1);
		var x = centerX;
		if(fourDigitShift){
			x = centerX - dc.getTextWidthInPixels("1", Gfx.FONT_SYSTEM_NUMBER_MILD).toDouble() / 4;
		}
		textWithIconOnCenter(
			dc,
			elapsedDistanceText,
			"",
			distUnitText,
			x,
			line2Y +
				(line3Y - line2Y - dc.getFontHeight(Gfx.FONT_SYSTEM_NUMBER_MILD)) / 2,
			Gfx.FONT_SYSTEM_NUMBER_MILD,
			display.distShift
		);

		var leftSegment = Application.Properties.getValue("leftSegment");
		var middleSegment = Application.Properties.getValue("middleSegment");
		var rightSegment = Application.Properties.getValue("rightSegment");
		var hr = currentHeartRate;
		var colorA = txtColor;
		var colorB = lineColor;
		if (hr != null && (leftSegment == 1 || middleSegment == 1)) {
			if (hr >= zoneInfo[4]) {
				colorA = 0xffffff;
				colorB = 0xff0000;
			} else if (hr >= zoneInfo[3]) {
				colorA = 0x000000;
				colorB = 0xffaa00;
			} else if (hr >= zoneInfo[2]) {
				colorA = 0x000000;
				colorB = 0x00ff00;
			} else if (hr >= zoneInfo[1]) {
				colorA = 0x000000;
				colorB = 0x00aaff;
			}
		}

		// middle field
		if (middleSegment == 5) {
			middleBox(dc, slopeColor, centerX, centerY, mid);
			dc.setColor(slopeColorText, -1);
			textWithIconOnCenter(dc, slopeText, slopeIcon, "%", centerX, centerY, Gfx.FONT_MEDIUM, 10);
		} else if (middleSegment == 1 && hr != null) {
			middleBox(dc, colorB, centerX, centerY, mid);
			dc.setColor(txtColor, -1);
			textWithIconOnCenter(dc, hr.format("%d"), "I", "", centerX, centerY, Gfx.FONT_MEDIUM, 10);
		} else if (middleSegment == 3) {
			textWithIconOnCenter(dc, formatTime(elapsedTime), "", "", centerX, centerY, Gfx.FONT_MEDIUM, 10);
		} else if (middleSegment == 4) {
			textWithIconOnCenter(dc, currentPower.format("%d"), "C", "", centerX, centerY, Gfx.FONT_MEDIUM, 10);
		}

		// left field
		if (leftSegment == 1 && hr != null) {
			dc.setColor(colorA, colorB);
			dc.drawText(display.hrOffset, line2Y, fontsport, "  I ", Gfx.TEXT_JUSTIFY_RIGHT);
			dc.setColor(txtColor, -1);
			dc.drawText(display.hrOffset + 2, y2, Gfx.FONT_MEDIUM, hr.format("%d"), Gfx.TEXT_JUSTIFY_LEFT);
		} else if (leftSegment == 2 || leftSegment == 3) {
			dc.setColor(txtColor, -1);
			dc.drawText(
				display.x2Offset,
				y2,
				Gfx.FONT_SMALL,
				formatTime(leftSegment == 2 ? timerTime : elapsedTime),
				Gfx.TEXT_JUSTIFY_LEFT
			);
		} else if (leftSegment == 4) {
			dc.setColor(txtColor, -1);
			dc.drawText(display.hrOffset, line2Y + 1, fontsport, "C", Gfx.TEXT_JUSTIFY_RIGHT);
			dc.drawText(display.hrOffset + 2, y2, Gfx.FONT_SMALL, currentPower.format("%d"), Gfx.TEXT_JUSTIFY_LEFT);
		}

		// right field
		if (rightSegment == 1 && currentCadence != null) {
			if (currentCadence > numberProp("cadenceRed", 120)) {
				dc.setColor(0xffffff, 0xff0000);
			} else if (currentCadence > numberProp("cadenceOrange", 100)) {
				dc.setColor(0x000000, 0xffaa00);
			} else if (currentCadence > numberProp("cadenceGreen", 80)) {
				dc.setColor(0x000000, 0x00ff00);
			} else if (currentCadence > numberProp("cadenceBlue", 60)) {
				dc.setColor(0x000000, 0x00aaff);
			} else {
				dc.setColor(txtColor, lineColor);
			}
			dc.drawText(width - display.hrOffset, line2Y, fontsport, " W  ", Gfx.TEXT_JUSTIFY_LEFT);
			dc.setColor(txtColor, -1);
			dc.drawText(width - display.hrOffset - 2, y2, Gfx.FONT_MEDIUM, currentCadence.format("%d"), Gfx.TEXT_JUSTIFY_RIGHT);
		} else if (rightSegment == 2 || rightSegment == 3) {
			var tx = 0;
			if (rightSegment == 3 && width >= 400) {
				tx = dc.getTextWidthInPixels("0", Gfx.FONT_SMALL).toDouble() / 3;
			}
			dc.setColor(txtColor, -1);
			dc.drawText(
				width - display.x2Offset + tx,
				y2,
				Gfx.FONT_SMALL,
				formatTime(rightSegment == 2 ? timerTime : elapsedTime),
				Gfx.TEXT_JUSTIFY_RIGHT
			);
		} else if (rightSegment == 4) {
			dc.setColor(txtColor, -1);
			dc.drawText(width - display.hrOffset + 1, line2Y + 1, fontsport, "C", Gfx.TEXT_JUSTIFY_LEFT);
			dc.drawText(width - display.hrOffset - 1, y2, Gfx.FONT_SMALL, currentPower.format("%d"), Gfx.TEXT_JUSTIFY_RIGHT);
		}

		dc.setColor(txtColor, -1);
		var hour = clockTime.hour;
		if (!systemSettings.is24Hour) {
			// Convert to 12-hour format
			if (hour > 12) {
				hour -= 12;
			} else if (hour == 0) {
				hour = 12;
			}
		}
		var clockText = hour + ":" + clockTime.min.format("%02d");
		dc.drawText(
			centerX,
			display.topShift,
			Gfx.FONT_SMALL,
			clockText,
			Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER
		);
		var clockRight = centerX + dc.getTextWidthInPixels(clockText, Gfx.FONT_SMALL) / 2;

		// average / max values under the arc
		var showCadence = Application.Properties.getValue("minMaxSegment") == 1;
		if (Application.Properties.getValue("toggleMinMax")) {
			showCadence = clockTime.sec % 6 < 3;
		}
		var avgText;
		var maxText;
		var avgIcon = "D";
		var maxIcon = "E";
		if (showCadence) {
			avgText = averageCadence.format("%d");
			maxText = maxCadence.format("%d");
			avgIcon = "X";
			maxIcon = "Y";
		} else {
			avgText = avgSpd.format("%.1f");
			maxText = maxSpd.format("%.1f");
		}
		var yv = centerY + display.halfShift;
		dc.drawText(mid, yv + 4, Gfx.FONT_MEDIUM, avgText, Gfx.TEXT_JUSTIFY_CENTER);
		dc.drawText(mid, yv - 12, fontsport, avgIcon, Gfx.TEXT_JUSTIFY_CENTER);
		dc.drawText(rightX, yv + 4, Gfx.FONT_MEDIUM, maxText, Gfx.TEXT_JUSTIFY_CENTER);
		dc.drawText(rightX, yv - 12, fontsport, maxIcon, Gfx.TEXT_JUSTIFY_CENTER);

		var sunsetText = "-:--";
		if (sunset != null) {
			sunsetText = sunset.hour + ":" + sunset.min.format("%02d");
		}
		drawBottom(dc, centerX, line3Y, height, temp, sunsetText);

		if (currentHeading != null) {
			var headDiff = currentHeading - compass;
			if (headDiff > 180) {
				headDiff = headDiff - 360;
			}
			if (headDiff > 40) {
				headDiff = 40;
			} else if (headDiff < -40) {
				headDiff = -40;
			}
			compass += headDiff / 2;
			if (compass < 0) {
				compass += 360;
			}
			dc.drawText(
				display.compasOffset - compass,
				height - 18,
				fontsport,
				"RQRJRKRLRMRNRORPRQRJRKR",
				Gfx.TEXT_JUSTIFY_LEFT
			);
		}

		drawStatus(dc, width, clockRight);

		var arcSegment = Application.Properties.getValue("arcSegment");
		if (arcSegment == 1) {
			gauge(
				dc,
				centerX,
				halfr,
				curSpd / 60,
				zoneColor(curSpd, numberProp("speedGreen", 15), numberProp("speedOrange", 25), numberProp("speedRed", 35))
			);
		}
		drawPowerArc(arcSegment, dc, centerX, halfr);

		dc.setColor(lineColor, bgColor);
		dc.setPenWidth(1);
		dc.drawLine(0, line1Y, width, line1Y);
		dc.drawLine(0, line2Y, width, line2Y);
		dc.drawLine(0, line3Y, width, line3Y);
	}

	function middleBox(dc, color, centerX, centerY, mid) {
		dc.setColor(color, -1);
		dc.fillRectangle(centerX - (mid + 30) / 2, centerY + 2, mid + 30, mid - 3);
	}

	function zoneColor(v, green, orange, red) {
		if (v > red) {
			return 0xff0000;
		}
		if (v > orange) {
			return 0xffaa00;
		}
		if (v > green) {
			return 0x00ff00;
		}
		return 0x00aaff;
	}

	// Top arc filled to ratio (0..1) with tick marks every 15 degrees
	function gauge(dc, c, r, ratio, color) {
		var deg = (ratio * 180).toNumber();
		if (deg > 179) {
			deg = 179;
		}
		deg++;
		dc.setPenWidth(display.arcPenWidth);
		dc.setColor(lineColor, -1);
		dc.drawArc(c, c, r, Gfx.ARC_CLOCKWISE, 180, 0);
		dc.setColor(color, -1);
		dc.drawArc(c, c, r, Gfx.ARC_CLOCKWISE, 180, 180 - deg);
		dc.setPenWidth(display.arcPenWidth * 2);
		for (var i = 15; i < 180; i += 15) {
			dc.setColor(deg > i ? color : lineColor, bgColor);
			dc.drawArc(c, c, r, Gfx.ARC_CLOCKWISE, 180 - i, 179 - i);
		}
	}


	// Temperature and sunset: bigger system font on larger displays, the whole
	// group centered so it stays inside the round screen
	function drawBottom(dc, centerX, line3Y, height, temp, sunsetText) {
		var fnt = display.bottomFont;
		if (fnt == null) {
			// small displays: original layout with the custom font
			var y = line3Y + display.tempSunsetShift;
			if (temp != null) {
				dc.setColor(0x00aaff, -1);
				dc.drawText(centerX - display.sunsetX, y, fontsport, "B", Gfx.TEXT_JUSTIFY_RIGHT);
				dc.setColor(txtColor, -1);
				dc.drawText(centerX - display.sunsetX + 2, y, font, temp.format("%d") + tempUnitText, Gfx.TEXT_JUSTIFY_LEFT);
			}
			dc.setColor(0xffaa00, -1);
			dc.drawText(centerX + display.sunsetX, y, fontsport, sunRise ? "Z" : "A", Gfx.TEXT_JUSTIFY_RIGHT);
			dc.setColor(txtColor, -1);
			dc.drawText(centerX + display.sunsetX + 2, y, font, sunsetText, Gfx.TEXT_JUSTIFY_LEFT);
			return;
		}
		var yc = (line3Y + height - 16) / 2;
		var gap = height / 40;
		// icon glyphs are drawn from the top; their visual center is ~11px below it
		var iconY = yc - 11;
		var vc = Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER;
		var sw = dc.getTextWidthInPixels(sunsetText, fnt);
		var sunW = dc.getTextWidthInPixels("A", fontsport) + 2 + sw;
		var x = centerX - sunW / 2;
		if (temp != null) {
			// the unit letter does not fit next to the bigger font on smaller screens
			var tempText = temp.format("%d") + "°";
			var thermoW = dc.getTextWidthInPixels("B", fontsport) + 2;
			var tw = dc.getTextWidthInPixels(tempText, fnt);
			x = centerX - (thermoW + tw + 2 * gap + sunW) / 2;
			dc.setColor(0x00aaff, -1);
			dc.drawText(x, iconY, fontsport, "B", Gfx.TEXT_JUSTIFY_LEFT);
			dc.setColor(txtColor, -1);
			dc.drawText(x + thermoW, yc, fnt, tempText, vc);
			x += thermoW + tw + 2 * gap;
		}
		dc.setColor(0xffaa00, -1);
		dc.drawText(x, iconY, fontsport, sunRise ? "Z" : "A", Gfx.TEXT_JUSTIFY_LEFT);
		dc.setColor(txtColor, -1);
		dc.drawText(x + sunW - sw, yc, fnt, sunsetText, vc);
	}

	// GPS and battery indicators scaled by display.iconScale. The battery's outer
	// edge is fitted inside the top arc (with a gap) and it grows towards the
	// clock; the GPS bars mirror it on the left side.
	function drawStatus(dc, width, clockRight) {
		var s = display.iconScale;
		var c = width / 2;
		var cy = display.topShift + 6;
		var w = (19 * s + 0.5).toNumber();
		var h = (9 * s + 0.5).toNumber();
		var y = cy - h / 2;

		// inner edge of the arc minus a gap of half the arc width
		var r = c - 4 - display.arcPenWidth;
		var dy = c - y;
		var right = (c + Math.sqrt(r * r - dy * dy)).toNumber();
		var x = right - 1 - w;

		// GPS bars, bottom aligned, mirrored to the battery
		var barW = (2 * s + 0.5).toNumber();
		var step = (3 * s + 0.5).toNumber();
		var gpsX = width - x - (3 * step + barW);
		var bottom = cy + (4 * s + 0.5).toNumber();
		var color = 0x00ff00;
		if (GPSaccuracy < 2) {
			color = 0xff0000;
		} else if (GPSaccuracy == 2) {
			color = 0xff5500;
		} else if (GPSaccuracy == 3) {
			color = 0xffaa00;
		}
		for (var i = 0; i < 4; i++) {
			var bh = ((2 * i + 2) * s + 0.5).toNumber();
			dc.setColor(GPSaccuracy > i ? color : lineColor, bgColor);
			dc.fillRectangle(gpsX + i * step, bottom - bh, barW, bh);
		}

		var pct = System.getSystemStats().battery;
		if (prop("batteryPercent")) {
			// aligned to the arc; if it would touch the clock use the narrow
			// custom font, then drop the "%"
			var txt = pct.format("%d") + "%";
			var fnt = Gfx.FONT_XTINY;
			var room = right - clockRight - 3;
			if (dc.getTextWidthInPixels(txt, fnt) > room) {
				fnt = font;
				if (dc.getTextWidthInPixels(txt, fnt) > room) {
					txt = pct.format("%d");
				}
			}
			dc.setColor(pct > 10 ? txtColor : 0xff0000, -1);
			dc.drawText(right, cy, fnt, txt, Gfx.TEXT_JUSTIFY_RIGHT | Gfx.TEXT_JUSTIFY_VCENTER);
			return;
		}

		// 1px outline is fine up to iconScale < 2
		dc.setColor(txtColor, -1);
		dc.drawRoundedRectangle(x, y, w, h, 1);
		var nubH = h - 2 * (3 * s + 0.5).toNumber();
		dc.fillRectangle(x + w, y + (h - nubH) / 2, 1, nubH);

		var cells = (pct / 25 + 1).toNumber();
		if (cells > 4) {
			cells = 4;
		}
		var inner = w - 4;
		var cellStep = (inner + 1) / 4;
		var cellW = cellStep - 1;
		var cx = x + 2 + (inner - (3 * cellStep + cellW)) / 2;
		dc.setColor(pct > 10 ? 0x00ff00 : 0xff0000, -1);
		for (var i = 0; i < cells; i++) {
			dc.fillRectangle(cx + i * cellStep, y + 2, cellW, h - 4);
		}
	}

	(:oldApi)
	function drawPowerArc(arcSegment, dc, c, halfr) {
	}

	(:newApi)
	function drawPowerArc(arcSegment, dc, c, halfr) {
		if (arcSegment == 3 && sporttype == 2) {
			var powerRed = numberProp("powerRed", 291);
			gauge(
				dc,
				c,
				halfr,
				currentPower.toFloat() / (powerRed + 100),
				zoneColor(currentPower, numberProp("powerGreen", 180), numberProp("powerOrange", 254), powerRed)
			);
		} else if (arcSegment == 2 || arcSegment == 3) {
			if (restingHR == null) {
				restingHR = 40;
			}
			var hr = currentHeartRate == null ? 0 : currentHeartRate;
			var colorB = lineColor;
			if (hr >= zoneInfo[4]) {
				colorB = 0xff0000;
			} else if (hr >= zoneInfo[3]) {
				colorB = 0xffaa00;
			} else if (hr >= zoneInfo[2]) {
				colorB = 0x00ff00;
			} else if (hr >= zoneInfo[1]) {
				colorB = 0x00aaff;
			}
			var hrate = (((hr - restingHR).toFloat() / (zoneInfo[5] - restingHR)) * 180).toNumber();
			if (hrate > 180) {
				hrate = 180;
			}
			if (hrate < 0) {
				hrate = 0;
			}

			dc.setPenWidth(display.arcPenWidth * 2);
			for (var i = 15; i < 180; i += 15) {
				dc.setColor(hrate >= i ? colorB : lineColor, bgColor);
				dc.drawArc(c, c, halfr, Gfx.ARC_CLOCKWISE, 180 - i, 179 - i);
			}
			dc.setPenWidth(display.arcPenWidth + 1);
			dc.setColor(lineColor, -1);
			dc.drawArc(c, c, halfr, Gfx.ARC_CLOCKWISE, 180, 0);

			if (hrate > 0) {
				dc.setPenWidth(display.arcPenWidth);
				dc.setColor(bgColor, -1);
				dc.drawArc(c, c, halfr, Gfx.ARC_CLOCKWISE, 180, 0);
				dc.setColor(colorB, -1);
				dc.drawArc(c, c, halfr, Gfx.ARC_CLOCKWISE, 180, 180 - hrate);
			}
		}
	}
}
